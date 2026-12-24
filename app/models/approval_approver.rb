# frozen_string_literal: true

class ApprovalApprover < ApplicationRecord
  STATES = %w[pending approved rejected replaced].freeze

  belongs_to :round, class_name: 'ApprovalRound', inverse_of: :approvers
  belongs_to :user

  def actionable_by?(person)
    return false unless person&.active? && user_id == person.id && round&.state == 'pending'

    issue = round.issue
    issue && issue.project.active? && person.allowed_to?(:view_approvals, issue.project) &&
      issue.visible?(person) && round.waiting_rows.include?(self)
  end

  validates :state, inclusion: { in: STATES }
end
