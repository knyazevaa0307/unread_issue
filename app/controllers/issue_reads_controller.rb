class IssueReadsController < ApplicationController
  before_action :find_user

  # Returns a plain-text counter for the given request type
  # ('assigned', 'unread' or 'updated').
  def count
    num_issues = 0
    query_id = (Setting.plugin_unread_issues || {})['assigned_issues'].to_i
    unless query_id.zero?
      begin
        query = IssueQuery.find(query_id)
        query.group_by = nil
      rescue ActiveRecord::RecordNotFound
        render plain: num_issues
        return
      end
    end

    case params[:req]
    when 'assigned'
      num_issues = query ? query.issue_count : @user.count_opened_assigned_issues
    when 'unread'
      num_issues = query ? unread_count_for(query) : @user.count_unread_issues
    when 'updated'
      num_issues = query ? updated_count_for(query) : @user.count_updated_issues
    end

    render plain: num_issues
  end

  # Statistics of issue views (who and when viewed the issue)
  def view_stats
    @issue_reads = @issue.issue_reads.includes(:user).order(read_date: :desc)
    respond_to do |format|
      format.html { render layout: !request.xhr? }
      format.js
    end
  end

  private

  def find_user
    @user = User.current
    return if params[:id].blank?

    begin
      @issue = Issue.visible.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      render_404
      return
    end
    render_403 unless User.current.allowed_to?(:view_issue_view_stats, @issue.project, global: true)
  end

  def unread_count_for(query)
    Issue.visible
      .joins(:status)
      .where(query.statement)
      .where("NOT EXISTS (SELECT 1 FROM #{IssueRead.table_name} ir WHERE ir.issue_id = #{Issue.table_name}.id AND ir.user_id = #{User.current.id})")
      .count
  end

  def updated_count_for(query)
    Issue.visible
      .joins(:status, :issue_reads)
      .where(query.statement)
      .where("#{IssueRead.table_name}.user_id = #{User.current.id}")
      .where("#{IssueRead.table_name}.read_date < #{Issue.table_name}.updated_on")
      .count
  end
end
