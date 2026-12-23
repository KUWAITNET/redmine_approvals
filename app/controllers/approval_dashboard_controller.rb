# frozen_string_literal: true

class ApprovalDashboardController < ApplicationController
  before_action :require_login
  before_action :find_project_by_project_id, :authorize, if: -> { params[:project_id].present? }
  menu_item :approvals

  def index
    return deny_access unless @project || Approvals::MyApprovals.visible?

    @tab = params[:tab].presence_in(Approvals::MyApprovals::TABS) || (@project ? 'pending' : 'waiting')
    @search = params[:q].to_s.strip.first(120)
    list = Approvals::MyApprovals.new(@project, @search).list(@tab)
    @pages = Paginator.new(list.count, per_page_option, params[:page])
    @rounds = list.limit(@pages.per_page).offset(@pages.offset)
  end
end
