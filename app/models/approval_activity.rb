# frozen_string_literal: true

class ApprovalActivity < ApplicationRecord
  def self.notes(issue)
    ids = where(round_id: ApprovalRound.where(issue_id: issue.id).select(:id)).select(:journal_id)
    Journal.visible(User.current).where(id: ids, journalized_id: issue.id, journalized_type: 'Issue')
           .where.not(notes: [nil, '']).order(id: :desc).limit(10).preload(:user)
  end
end
