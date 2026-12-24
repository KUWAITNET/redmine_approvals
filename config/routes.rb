# frozen_string_literal: true

Rails.application.routes.draw do
  post 'approvals/mattermost', to: 'approval_mattermost#create', as: :approval_mattermost
  post 'approvals/reminders', to: 'approval_dashboard#reminders', as: :approval_reminders
  post 'approvals/views', to: 'approval_dashboard#save_view', as: :approval_views
  delete 'approvals/views/:id', to: 'approval_dashboard#delete_view', as: :approval_view
  get 'approvals', to: 'approval_dashboard#index', as: :approvals
  get 'projects/:project_id/approvals', to: 'approval_dashboard#index', as: :project_approvals
  get 'projects/:project_id/approval_settings', to: 'approval_settings#show'
  patch 'projects/:project_id/approval_settings', to: 'approval_settings#update', as: :project_approval_settings
  post 'issues/:issue_id/approvals', to: 'approvals#create', as: :issue_approvals
  %w[approve reject ask_again swap add remove reorder cancel].each do |action|
    post "issues/:issue_id/approvals/#{action}", to: "approvals##{action}", as: "#{action}_issue_approvals"
  end
end
