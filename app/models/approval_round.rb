# frozen_string_literal: true

class ApprovalRound < ApplicationRecord
  STATES = %w[pending approved rejected cancelled].freeze

  has_many :activities, class_name: 'ApprovalActivity', foreign_key: :round_id, dependent: :delete_all
  belongs_to :issue
  belongs_to :requester, class_name: 'User'
  has_many :approvers, -> { order(:position, :id) },
           class_name: 'ApprovalApprover', foreign_key: :round_id, inverse_of: :round, dependent: :delete_all

  validates :state, inclusion: { in: STATES }
  validates :mode, inclusion: { in: ApprovalProjectSetting::MODES }

  def self.latest_for(issue)
    latest_for_id(issue.id) if issue.persisted?
  end

  def self.latest_for_id(issue_id)
    where(issue_id: issue_id).order(number: :desc).first if issue_id
  end

  # The project's approval order when the round started (never changes afterwards).
  def parallel?
    mode == 'parallel'
  end

  # The first approver who has not decided yet.
  def waiting_on
    approvers.detect { |a| a.state == 'pending' }&.user
  end

  # The rows being waited on: every pending approver in a parallel round, else the first pending one.
  def waiting_rows
    pending = approvers.select { |a| a.state == 'pending' }
    parallel? ? pending : pending.first(1)
  end

  # Their users (nil for a deleted user), in list order.
  def waiting_on_users
    waiting_rows.map(&:user)
  end

  # [decided, total]; replaced approvers are not counted at all.
  def progress
    active = approvers.reject { |a| a.state == 'replaced' }
    [active.count { |a| a.state == 'approved' }, active.size]
  end
end
