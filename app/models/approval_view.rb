# frozen_string_literal: true

class ApprovalView < ApplicationRecord
  COLUMNS = {
    'project' => :field_project, 'subject' => :field_subject, 'requester' => :label_approvals_requester,
    'approval' => :label_approvals_title, 'mode' => :label_approvals_mode,
    'created' => :field_created_on, 'updated' => :field_updated_on
  }.freeze
  DEFAULT_COLUMNS = %w[project subject requester approval updated].freeze
  SORTS = %w[newest oldest issue_desc issue_asc subject].freeze

  serialize :options, type: Hash, coder: JSON
  validates :name, presence: true, length: { maximum: 80 }

  def self.mine(project = nil)
    where(user_id: User.current.id, project_key: project&.id || 0)
  end

  def self.normalize(input, project = nil)
    selected = Array(input[:columns]).select { |key| COLUMNS.key?(key) }
    selected = DEFAULT_COLUMNS if selected.empty?
    {
      'columns' => COLUMNS.keys & (selected + ['subject']),
      'sort' => input[:sort].presence_in(SORTS) || 'newest',
      'tab' => input[:tab].presence_in(Approvals::MyApprovals::TABS) || (project ? 'pending' : 'waiting'),
      'q' => input[:q].to_s.strip.first(120)
    }
  end
end
