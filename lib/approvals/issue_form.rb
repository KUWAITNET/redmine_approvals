# frozen_string_literal: true

module Approvals
  module IssueForm
    def self.included(base)
      # The switch of the ticket form (and the API). New tickets: people who may request approvals.
      # Existing tickets: anyone who sees approvals; Flow decides who may start or cancel a round.
      base.safe_attributes 'approval_requested', 'approval_approver_ids', 'approval_seen',
                           if: lambda { |issue, user|
                             user.allowed_to?(issue.new_record? ? :request_approvals : :view_approvals, issue.project)
                           }
      base.validate :approvals_need_approvers
      base.after_commit :approvals_apply_switch, on: %i[create update]
    end

    # Requesters approve their own row immediately, so only other users block this save.
    def self.proposed_approvers(issue, round)
      return unless issue.approval_switch == '1'

      flow = Flow.new(issue, User.current)
      return unless flow.can_ask?(round)

      flow.pick(issue.approval_approver_ids).reject { |user| user.id == User.current.id }
    end

    attr_accessor :approval_requested, :approval_approver_ids

    # Sent back by the edit form (Flow.seen of the round it was drawn from). When the round has
    # moved on since, the form's switch is stale and is ignored; the REST API sends none.
    attr_accessor :approval_seen

    # The switch value, unless the form it came from is out of date (then nobody asked for anything).
    # One rule for the validations, the save and the form: Redmine's AJAX refresh of the form
    # (status, tracker, project, category) re-draws it with a fresh marker, so the form must show
    # this value, not the raw posted one, or the next save would honour a stale switch.
    def approval_switch
      return nil if approval_requested.nil?
      return nil if approval_seen && approval_seen != Approvals::Flow.seen(ApprovalRound.latest_for(self))

      approval_requested
    end

    private

    def approval_requested?
      approval_switch == '1' && project.present?
    end

    # Switch on with nobody to ask: refuse the save (when a round could start from it).
    def approvals_need_approvers
      return unless approval_requested?

      flow = Approvals::Flow.new(self, User.current)
      return unless flow.can_ask?(ApprovalRound.latest_for(self))
      return unless flow.pick(approval_approver_ids).empty?

      errors.add(:base, I18n.t(:error_approvals_no_approvers))
    end

    # Runs after the ticket is saved: switch on starts a round, switch off cancels the waiting one
    # (both exactly like the panel buttons, same rules). Anything the user may not do is ignored.
    def approvals_apply_switch
      requested = approval_switch
      return if requested.nil?

      ids = approval_approver_ids
      self.approval_requested = nil # one run per save, whatever saves this object next
      # Flow works on its own copy: the controller still needs this object's current_journal
      # (it reads it right after the save) and Flow's journal writer resets it.
      copy = Issue.find(id)
      flow = Approvals::Flow.new(copy, User.current)
      round = ApprovalRound.latest_for(copy)
      if requested == '1'
        flow.start(ids) if flow.can_ask?(round)
      elsif round&.state == 'pending'
        flow.cancel
      end
    rescue Approvals::Flow::Denied => e
      Rails.logger.warn "approvals: switch ignored for issue ##{id}: #{e.message}"
    end
  end
end
