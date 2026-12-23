# frozen_string_literal: true

class ApprovalSettingsController < ApplicationController
  before_action :find_project_by_project_id, :authorize

  def show; end

  def update
    setting = ApprovalProjectSetting.find_or_initialize_by(project_id: @project.id)
    attributes = {
      default_on: Approvals::FORM ? params[:default_on] == '1' : setting.default_on,
      default_approver_ids: Array(params[:default_approver_ids]),
      locked_status_ids: Array(params[:locked_status_ids]),
      approved_status_id: params[:approved_status_id].presence&.to_i
    }
    # A save that sends no (or an unknown) approval order keeps the stored one.
    mode = params[:approval_mode]
    attributes[:approval_mode] = mode if ApprovalProjectSetting::MODES.include?(mode)
    setting.update!(attributes)
    flash[:notice] = l(:notice_successful_update)
    redirect_to project_approval_settings_path(@project)
  end
end
