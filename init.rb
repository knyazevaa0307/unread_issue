Redmine::Plugin.register :unread_issues do
  name 'Unread Issues plugin'
  author 'Vladimir Pitin, Danil Kukhlevskiy (Redmine 6 adaptation)'
  description 'Marks unread issues and issues with unread changes in the issue lists'
  version '1.0.0'
  url 'http://pitin.su'
  author_url 'http://pitin.su'

  settings partial: 'unread_issues/settings'

  project_module :issue_tracking do
    permission :view_issue_view_stats, { issue_reads: [:view_stats] }
  end

  # Hide the "Home" menu item (original plugin behaviour)
  delete_menu_item :top_menu, :home

  # "My page" is renamed to "My issues" and shows unread/updated counters
  delete_menu_item :top_menu, :my_page
  menu :top_menu, :my_page,
    { controller: 'my', action: 'page' },
    caption: Proc.new { User.current.my_page_caption },
    if: Proc.new { User.current.logged? },
    first: true
end

Rails.application.config.to_prepare do
  UnreadIssues::Hooks.load_hooks
  Issue.include UnreadIssues::IssuePatch
  User.include UnreadIssues::UserPatch
  IssuesController.include UnreadIssues::IssuesControllerPatch
  IssueQuery.include UnreadIssues::IssueQueryPatch
end
