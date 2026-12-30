module UnreadIssues
  module IssueQueryPatch
    def self.included(base)
      base.send :include, InstanceMethods

      base.class_eval do
        alias_method :joins_for_order_statement_without_uis, :joins_for_order_statement
        alias_method :joins_for_order_statement, :joins_for_order_statement_with_uis
        alias_method :available_filters_without_uis, :available_filters
        alias_method :available_filters, :available_filters_with_uis

        add_available_column QueryColumn.new(:uis_unread,
          sortable: lambda {
            "CASE WHEN (#{IssueStatus.table_name}.is_closed = #{connection.quoted_false}) AND uis_ir.id IS NULL THEN 1 ELSE 0 END"
          },
          groupable: true,
          caption: :unread_issues_label_filter_unread)

        add_available_column QueryColumn.new(:uis_updated,
          sortable: lambda {
            "CASE WHEN (#{IssueStatus.table_name}.is_closed = #{connection.quoted_false}) AND uis_ir.read_date < #{Issue.table_name}.updated_on THEN 1 ELSE 0 END"
          },
          groupable: true,
          caption: :unread_issues_label_filter_updated)
      end
    end

    module InstanceMethods
      # Adds the issue_reads join for the assigned user so that the
      # uis_unread / uis_updated columns can be sorted and grouped.
      def joins_for_order_statement_with_uis(order_options)
        joins = joins_for_order_statement_without_uis(order_options) || +''
        if order_options &&
           (order_options.include?('uis_unread') || order_options.include?('uis_updated')) &&
           !joins.include?('uis_ir')
          joins << " LEFT JOIN #{IssueRead.table_name} uis_ir ON uis_ir.issue_id = #{Issue.table_name}.id AND uis_ir.user_id = #{Issue.table_name}.assigned_to_id"
        end
        joins.presence
      end

      def available_filters_with_uis
        @available_filters = available_filters_without_uis

        @available_filters['uis_unread'] = {
          type: :list, order: 7,
          values: [[l(:general_text_Yes), '1'], [l(:general_text_No), '0']],
          name: l(:unread_issues_label_filter_unread),
          caption: l(:unread_issues_label_filter_unread)
        }
        @available_filters['uis_updated'] = {
          type: :list, order: 8,
          values: [[l(:general_text_Yes), '1'], [l(:general_text_No), '0']],
          name: l(:unread_issues_label_filter_updated),
          caption: l(:unread_issues_label_filter_updated)
        }

        @available_filters
      end

      # Filter: issue is not closed and has not been read by its assignee yet
      def sql_for_uis_unread_field(field, operator, value)
        return '' if value.blank?

        truthy = value.map(&:to_s).include?('1')
        op = (operator == '!') ? !truthy : truthy
        exists = "EXISTS(SELECT 1 FROM #{IssueRead.table_name} uis_ir WHERE uis_ir.issue_id = #{Issue.table_name}.id AND uis_ir.user_id = #{Issue.table_name}.assigned_to_id)"
        condition = "(#{IssueStatus.table_name}.is_closed = #{connection.quoted_false} AND NOT #{exists})"
        op ? "(#{condition})" : "(NOT (#{condition}))"
      end

      # Filter: issue is not closed and was updated after the assignee last read it
      def sql_for_uis_updated_field(field, operator, value)
        return '' if value.blank?

        truthy = value.map(&:to_s).include?('1')
        op = (operator == '!') ? !truthy : truthy
        exists = "EXISTS(SELECT 1 FROM #{IssueRead.table_name} uis_ir WHERE uis_ir.issue_id = #{Issue.table_name}.id AND uis_ir.user_id = #{Issue.table_name}.assigned_to_id AND uis_ir.read_date < #{Issue.table_name}.updated_on)"
        condition = "(#{IssueStatus.table_name}.is_closed = #{connection.quoted_false} AND #{exists})"
        op ? "(#{condition})" : "(NOT (#{condition}))"
      end
    end
  end
end
