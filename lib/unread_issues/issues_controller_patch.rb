module UnreadIssues
  module IssuesControllerPatch
    def self.included(base)
      base.send :include, InstanceMethods

      base.class_eval do
        after_action :make_issue_read, only: [:show]
      end
    end

    module InstanceMethods
      def make_issue_read
        return if @issue.nil? || !User.current.logged?

        issue_read = IssueRead.find_or_initialize_by(user_id: User.current.id, issue_id: @issue.id)
        issue_read.read_date = Time.now.current_with_precision
        issue_read.save!
      rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
        # Another request/thread has just recorded the view - ignore
      end
    end
  end
end
