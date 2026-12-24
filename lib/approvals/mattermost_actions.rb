# frozen_string_literal: true

module Approvals
  module MattermostActions
    module_function

    def callback
      return unless Setting.plugin_approvals['mattermost_actions'] == '1'

      url = Rails.application.routes.url_helpers.approval_mattermost_url(Mailer.default_url_options)
      url if url.start_with?('https://')
    end

    def encryptor
      key = Rails.application.key_generator.generate_key('approvals/mattermost/v1', 32)
      ActiveSupport::MessageEncryptor.new(key, cipher: 'aes-256-gcm', serializer: JSON)
    end

    def buttons(row, target, channel)
      url = callback
      return unless url && target.present? && channel.present?

      actions = %w[approve reject].map do |action|
        data = [row.id, row.user_id, row.user.mail, Mattermost.url, target, channel, action]
        token = encryptor.encrypt_and_sign(data, expires_in: 7.days)
        { id: action, name: I18n.t("label_approvals_#{action}"), type: 'button',
          style: action == 'approve' ? 'success' : 'danger',
          integration: { url: url, context: { approval_token: token } } }
      end
      { attachments: [{ actions: actions }] }
    end

    def verify(payload)
      dialog = payload['type'] == 'dialog_submission'
      token = dialog ? payload['state'] : payload.dig('context', 'approval_token')
      return unless token.is_a?(String) && callback

      data = encryptor.decrypt_and_verify(token)
      return unless data

      id, user_id, email, server, target, channel, action = data
      return unless dialog == (action == 'reason') && server == Mattermost.url
      return unless target == payload['user_id'] && channel == payload['channel_id']

      row = ApprovalApprover.find_by(id: id, user_id: user_id)
      return unless row && row.user&.mail == email && row.actionable_by?(row.user)

      return unless Mattermost.matches_account?(row.user, target)

      [row, action, data]
    rescue ActiveSupport::MessageEncryptor::InvalidMessage, TypeError
      nil
    end

    def dialog(data, trigger)
      state = encryptor.encrypt_and_sign(data[0...-1] + ['reason'], expires_in: 10.minutes)
      { trigger_id: trigger, url: callback,
        dialog: { title: I18n.t(:label_approvals_reject), submit_label: I18n.t(:label_approvals_confirm_reject),
                  state: state, elements: [{ display_name: I18n.t(:label_approvals_reason), name: 'reason',
                                             type: 'textarea', optional: false }] } }
    end
  end
end
