# frozen_string_literal: true

module Approvals
  class Hooks < Redmine::Hook::ViewListener
    render_on :view_issues_show_details_bottom, partial: 'approvals/panel'
    render_on :view_issues_form_details_bottom, partial: 'approvals/form_switch'

    ISSUE_ACTIONS = (Approvals::FORM ? %w[show new create edit update] : %w[show new create]).freeze

    def controller_issues_new_before_save(context)
      return if FORM

      NewRequest.capture(context[:issue], context[:params][:issue] || {})
    end

    def controller_issues_new_after_save(context)
      return if FORM

      NewRequest.apply(context[:issue])
    rescue Flow::Denied => e
      context[:controller].flash[:warning] = e.message
    end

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
