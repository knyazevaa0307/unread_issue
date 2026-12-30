module UnreadIssues
  module IssuePatch
    def self.included(base)
      base.send :include, InstanceMethods

      base.class_eval do
        has_many :issue_reads, dependent: :delete_all

        # Read marker of the current user for this issue
        has_one :user_read, -> { where "#{IssueRead.table_name}.user_id = #{User.current.id}" },
          class_name: 'IssueRead', foreign_key: 'issue_id'

        # Read marker of the assigned user for this issue (used by queries/lists)
        has_one :user_read_list, -> { where "#{IssueRead.table_name}.user_id = #{Issue.table_name}.assigned_to_id" },
          class_name: 'IssueRead', foreign_key: 'issue_id'

        alias_method :css_classes_without_unread_issues, :css_classes
        alias_method :css_classes, :css_classes_with_unread_issues
      end
    end

    module InstanceMethods
      def css_classes_with_unread_issues
        s = css_classes_without_unread_issues.to_s.dup
        s << ' unread' if uis_unread
        s << ' updated' if uis_updated
        s
      end

      def uis_read_date
        user_read_list&.read_date
      end

      # Issue is not closed and was never viewed by the current user
      def uis_unread
        !closed? && user_read.nil?
      end

      # Issue was updated after the current user last viewed it
      def uis_updated
        !closed? && user_read && user_read.read_date && updated_on && user_read.read_date < updated_on
      end
    end
  end
end
