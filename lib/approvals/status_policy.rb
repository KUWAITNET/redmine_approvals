# frozen_string_literal: true

module Approvals
  # The only approval rule registered on ordinary Redmine issue saves.
  class StatusPolicy < ActiveModel::Validator
    def validate(issue)
      return unless issue.new_record? || issue.will_save_change_to_status_id?
      return unless issue.project

      setting = ApprovalProjectSetting.for(issue.project)
      return unless setting&.locked_status_ids&.include?(issue.status_id)

      round = ApprovalRound.latest_for(issue)
      waiting = case round&.state
                when 'pending' then round.waiting_on_users
                when 'rejected' then [round.requester]
                else requested_now(issue, round, setting)
                end
      return if waiting.empty? && !%w[pending rejected].include?(round&.state)

      names = Flow.names_of(waiting)
      issue.errors.add(:base, I18n.t(:error_approvals_locked, name: names))
    end

    private

    def requested_now(issue, round, setting)
      return [] unless FORM && issue.approval_switch == '1'

      flow = Flow.new(issue, User.current)
      return [] unless flow.can_ask?(round)

      users = flow.pick(issue.approval_approver_ids).reject { |u| u.id == User.current.id }
      setting.parallel? ? users : users.first(1)
    end
  end
end
