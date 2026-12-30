# frozen_string_literal: true

Redmine::Plugin.register :approvals do
  name 'Approvals'
  author 'KUWAITNET'
  url 'https://github.com/KUWAITNET/redmine_approvals'
  author_url 'https://kuwaitnet.com'
  description 'Ticket approvals: inline approve/reject, status locks, notifications.'
  version '2.2.1'
  requires_redmine version_or_higher: '6.1.0'
  settings default: { 'mattermost_url' => '', 'mattermost_token_file' => '' }, partial: 'settings/approvals'

  project_module :approvals do
    permission :view_approvals, { approval_dashboard: [:index], approvals: %i[approve reject swap add remove reorder cancel] }, read: true
    permission :request_approvals, { approvals: %i[create ask_again] }
    permission :manage_approvals, { approval_settings: %i[show update] }
  end
end

module Approvals
  FORM = ENV['APPROVALS_ISSUE_FORM'] == '1'
  QUERY = ENV['APPROVALS_ISSUE_QUERY'] == '1'
end

require_relative 'lib/approvals/journal_writer'
require_relative 'lib/approvals/policies/status_policy'
require_relative 'lib/approvals/integrations/issue_validator'
Rails.application.config.filter_parameters.concat([:mattermost_token_file, :approval_token, :submission, /\Astate\z/])
require_relative 'lib/approvals/mattermost_actions'
require_relative 'lib/approvals/mattermost'
require_relative 'lib/approvals/mattermost_settings'
require_relative 'lib/approvals/notifier'
require_relative 'lib/approvals/flow'
require_relative 'lib/approvals/new_request' unless Approvals::FORM
require_relative 'lib/approvals/hooks'
require_relative 'lib/approvals/issue_form' if Approvals::FORM
require_relative 'lib/approvals/issue_query_patch' if Approvals::QUERY
require_relative 'lib/approvals/my_approvals'

Redmine::MenuManager.map :top_menu do |menu|
  menu.push :my_approvals, Approvals::MyApprovals::URL, after: :my_page,
            caption: proc { Approvals::MyApprovals.caption }, if: proc { Approvals::MyApprovals.visible? }
end

Redmine::MenuManager.map :project_menu do |menu|
  menu.push :approvals, { controller: 'approval_dashboard', action: 'index' },
            param: :project_id, caption: :label_approvals
  menu.push :approval_settings, { controller: 'approval_settings', action: 'show' },
            param: :project_id, caption: :label_approval_settings
end

Rails.application.config.after_initialize do
  SettingsController.include Approvals::MattermostSettings
  unless Issue.reflect_on_association(:approval_rounds)
    Issue.has_many :approval_rounds, dependent: :destroy
  end
  validator = Approvals::Integrations::IssueValidator
  unless Issue.validators.grep(validator).any?
    Issue.validates_with validator
    Issue.before_save Issue.validators.grep(validator).first, prepend: true
  end
  Issue.include Approvals::IssueForm if Approvals::FORM && !(Issue < Approvals::IssueForm)
  if Approvals::QUERY
    Issue.include Approvals::IssueQueryPatch::Column unless Issue < Approvals::IssueQueryPatch::Column
    IssueQuery.prepend Approvals::IssueQueryPatch unless IssueQuery < Approvals::IssueQueryPatch
  end
end
