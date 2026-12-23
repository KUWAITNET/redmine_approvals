# frozen_string_literal: true

module Approvals
  # Only the new issue submitted by this request should see its proposed approvers.
  class NewRequest < ActiveSupport::CurrentAttributes
    attribute :issue, :ids

    def self.capture(record, params)
      reset
      return unless params[:approval_requested] == '1'
      return unless Flow.new(record, User.current).can_ask?(nil)

      self.issue = record
      self.ids = params[:approval_approver_ids]
    end

    def self.approvers(record)
      return unless issue.equal?(record)

      Flow.new(record, User.current).pick(ids)
    end

    def self.apply(record)
      return unless issue.equal?(record)

      selected = ids
      reset
      Flow.new(Issue.find(record.id), User.current).start(selected)
    end
  end
end
