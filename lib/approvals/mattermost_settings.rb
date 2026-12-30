# frozen_string_literal: true

module Approvals
  # Redmine persists the entire plugin form. Reject a pasted bot token before that write.
  module MattermostSettings
    extend ActiveSupport::Concern

    included do
      before_action :check_approvals_token_file, only: :plugin
    end

    private

    def check_approvals_token_file
      return unless request.post? && params[:id] == 'approvals'

      path = params.dig(:settings, :mattermost_token_file)
      return if path.nil? || (path.is_a?(String) && !Mattermost::TOKEN.match?(path.strip))

      flash[:error] = l(:error_approvals_token_file)
      redirect_to plugin_settings_path('approvals')
    end
  end
end
