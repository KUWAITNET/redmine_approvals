# frozen_string_literal: true

class ApprovalDashboardController < ApplicationController
  before_action :require_login
  before_action :find_project_by_project_id, if: -> { params[:project_id].present? }
  before_action :check_access
  menu_item :approvals

  def index
    @views = ApprovalView.mine(@project).order(:name)
    @view = @views.find(params[:view_id]) if params[:view_id].present?
    @filters = @view ? @view.options : ApprovalView.normalize(params, @project)
    @tab = @filters['tab']
    list = Approvals::MyApprovals.new(@project, @filters['q']).list(@tab, @filters['sort'])
    @pages = Paginator.new(list.count, per_page_option, params[:page])
    @rounds = list.limit(@pages.per_page).offset(@pages.offset)
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  def reminders
    hours = params[:hours].to_s
    return render_404 unless ApprovalReminder::INTERVALS.keys.map(&:to_s).include?(hours)

    policy = ApprovalReminder.find_or_initialize_by(user: User.current)
    policy.update!(hours: hours.to_i)
    flash[:notice] = l(:notice_successful_update)
    redirect_to approvals_path
  end

  def save_view
    views = ApprovalView.mine(@project)
    view = views.find_or_initialize_by(name: params[:name].to_s.strip)
    view.options = ApprovalView.normalize(params, @project)
    view.preferred = !@project && params[:preferred] == '1'
    ApprovalView.transaction do
      views.where(preferred: true).where.not(id: view.id).update_all(preferred: false) if view.preferred?
      view.save!
    end
    redirect_to dashboard_path(view_id: view.id)
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    flash[:error] = l(:error_approval_view_name)
    redirect_to dashboard_path
  end

  def delete_view
    ApprovalView.mine(@project).find(params[:id]).destroy!
    redirect_to dashboard_path
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  private

  def check_access
    allowed = @project ? User.current.allowed_to?(:view_approvals, @project) : Approvals::MyApprovals.visible?
    deny_access unless allowed
  end

  def dashboard_path(options = {})
    @project ? project_approvals_path(@project, options) : approvals_path(options)
  end
end
