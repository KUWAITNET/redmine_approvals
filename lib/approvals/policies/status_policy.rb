# frozen_string_literal: true

module Approvals
  module Policies
    module StatusPolicy
      # nil allows the transition. A blocked round stays blocked even if its users were deleted.
      # Only resolve a proposed request when no existing round controls the transition.
      def self.blockers(issue_id:, status_id:, setting:)
        return unless setting&.locked_status_ids&.include?(status_id)

        round = ApprovalRound.latest_for_id(issue_id)
        case round&.state
        when 'pending' then round.waiting_on_users
        when 'rejected' then [round.requester]
        when nil, 'cancelled'
          proposed = yield(round) if block_given?
          return if proposed.nil? || proposed.empty?

          setting.parallel? ? proposed : proposed.first(1)
        end
      end
    end
  end
end
