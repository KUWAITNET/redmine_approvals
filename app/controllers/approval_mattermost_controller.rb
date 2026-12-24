# frozen_string_literal: true

# Server-to-server JSON only. No browser sessions or Redmine credentials.
class ApprovalMattermostController < ActionController::API
  def create
    return head :unsupported_media_type unless request.media_type == 'application/json'

    payload = request.request_parameters
    row, action, data = Approvals::MattermostActions.verify(payload)
    return unavailable unless row

    previous = User.current
    begin
      User.current = row.user
      flow = Approvals::Flow.new(row.round.issue, row.user, expected_row: row.id)
      case action
      when 'approve'
        flow.approve
        render json: { update: { message: "#{Approvals::Notifier.url_of(flow.issue)} — #{I18n.t(:label_approvals_approved)}",
                                 props: { attachments: [] } } }
      when 'reject'
        return unavailable unless payload['trigger_id'].present?

        dialog = Approvals::MattermostActions.dialog(data, payload['trigger_id'])
        return unavailable unless Approvals::Mattermost.open_dialog(dialog)

        render json: {}
      when 'reason'
        return unavailable if payload['cancelled'] || !payload['submission'].is_a?(Hash)

        reason = payload.dig('submission', 'reason')
        unless reason.is_a?(String) && reason.present?
          return render json: { errors: { reason: I18n.t(:error_approvals_reason_required) } }
        end
        flow.reject(reason)
        render json: {}
      end
    ensure
      User.current = previous
    end
  rescue Approvals::Flow::Denied, ActiveRecord::RecordNotFound, ActiveRecord::StaleObjectError
    unavailable
  end

  private

  def unavailable
    render json: { error: I18n.t(:error_approval_mm_invalid) }, status: :forbidden
  end
end
