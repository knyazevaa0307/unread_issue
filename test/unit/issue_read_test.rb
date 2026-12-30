require File.expand_path('../../../../test/test_helper', __FILE__)

class IssueReadTest < ActiveSupport::TestCase
  fixtures :issues, :users, :projects

  def setup
    @user = users(:eric)
    @issue = issues(:issues_001)
    User.current = @user
  end

  def test_records_view
    assert_difference 'IssueRead.count', 1 do
      get :show, params: { id: @issue.id }
      assert_response :success
    end

    read = IssueRead.find_by(user_id: @user.id, issue_id: @issue.id)
    assert_not_nil read
    assert read.read_date <= Time.now.current_with_precision
  end

  def test_second_view_updates_read_date
    IssueRead.create!(user: @user, issue: @issue, read_date: 2.days.ago)
    assert_no_difference 'IssueRead.count' do
      get :show, params: { id: @issue.id }
    end
    assert_operator IssueRead.find_by(user_id: @user.id, issue_id: @issue.id).read_date, :>, 1.day.ago
  end

  def test_unread_and_updated_flags
    issue = Issue.new(id: 1, project: @issue.project, author: @user,
                      tracker: @issue.tracker, status_id: 1, subject: 'test')
    assert issue.uis_unread
    assert_not issue.uis_updated

    issue.user_read = IssueRead.new(read_date: Time.now.current_with_precision)
    issue.updated_on = 1.hour.ago
    assert_not issue.uis_unread
    assert issue.uis_updated
  end
end
