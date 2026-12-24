# frozen_string_literal: true

class ApprovalReminder < ApplicationRecord
  INTERVALS = {
    0 => :off, 1 => :hourly, 2 => :two_hours, 4 => :four_hours, 6 => :six_hours,
    8 => :eight_hours, 12 => :twelve_hours, 24 => :daily, 48 => :two_days,
    72 => :three_days, 168 => :weekly
  }.freeze

  belongs_to :user
  validates :hours, inclusion: { in: INTERVALS.keys }

  def self.run
    where(hours: INTERVALS.keys - [0]).find_each do |policy|
      policy.send_due
    end
  end

  def send_due
    cutoff = hours.hours.ago
    return if hours.zero? || updated_at > cutoff || !user&.active?

    rows = ApprovalApprover.joins(:round).where(user_id: user_id, state: 'pending', approval_rounds: { state: 'pending' })
    rows.where('last_notice_at IS NULL OR last_notice_at <= ?', cutoff).find_each do |row|
      round = row.round
      next unless row.actionable_by?(user)

      # Claim once even when two scheduled runs overlap. Never hold a lock across delivery.
      claimed = ApprovalApprover.where(id: row.id, state: 'pending', last_notice_at: row.last_notice_at)
                                .update_all(last_notice_at: Time.current)
      Approvals::Notifier.notify(:reminder, round, round.requester, to: user) if claimed == 1
    end
  end
end
