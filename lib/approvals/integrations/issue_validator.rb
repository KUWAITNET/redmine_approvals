# frozen_string_literal: true

module Approvals
  module Integrations
    class IssueValidator < ActiveModel::Validator
      def validate(issue)
        return unless issue.new_record? || issue.will_save_change_to_status_id?
        return unless issue.project

        proposed = NewRequest.approvers(issue) if !FORM && issue.new_record?
        if proposed&.empty?
          issue.errors.add(:base, I18n.t(:error_approvals_no_approvers))
          return true
        end

        blockers = Policies::StatusPolicy.blockers(
          issue_id: issue.persisted? ? issue.id : nil,
          status_id: issue.status_id,
          setting: ApprovalProjectSetting.for(issue.project)
        ) do |round|
          if FORM
            IssueForm.proposed_approvers(issue, round)
          elsif proposed
            proposed.reject { |user| user.id == User.current.id }
          end
        end
        return unless blockers

        issue.errors.add(:base, I18n.t(:error_approvals_locked, name: Flow.names_of(blockers)))
        true
      end

      # Redmine closes duplicates via update_attribute, bypassing validation.
      # Recheck at write time, before Redmine runs its own save callbacks.
      def before_save(issue)
        throw :abort if validate(issue)
      end
    end
  end
end
