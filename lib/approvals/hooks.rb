# frozen_string_literal: true

module Approvals
  class Hooks < Redmine::Hook::ViewListener
    render_on :view_issues_show_details_bottom, partial: 'approvals/panel'
    render_on :view_issues_form_details_bottom, partial: 'approvals/form_switch' if Approvals::FORM

    ISSUE_ACTIONS = (Approvals::FORM ? %w[show new create edit update] : %w[show]).freeze

    # Assets load on the ticket page and the ticket forms only.
    def view_layouts_base_html_head(context = {})
      controller = context[:controller]
      return '' unless controller.is_a?(IssuesController) && ISSUE_ACTIONS.include?(controller.action_name)

      return '' if context[:project] && !context[:project].module_enabled?(:approvals)

      stylesheet_link_tag('approvals', plugin: 'approvals') +
        javascript_include_tag('approvals', plugin: 'approvals')
    end
  end
end
