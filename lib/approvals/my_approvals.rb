# frozen_string_literal: true

module Approvals
  # The menu, dashboard and My page block share the same visibility and turn rules.
  class MyApprovals
    URL = { controller: 'approval_dashboard', action: 'index' }
    TABS = %w[waiting requested pending approved rejected cancelled history].freeze

    def self.visible?
      User.current.logged? && User.current.allowed_to?(:view_approvals, nil, global: true)
    end

    def self.caption
      count = new.rounds('waiting').count
      label = I18n.t(:label_approvals_mine)
      count.positive? ? "#{label} (#{count})" : label
    end

    def initialize(project = nil, search = nil)
      @user = User.current
      projects = Project.active.where(Project.allowed_to_condition(@user, :view_approvals))
      @issues = Issue.visible(@user).where(project_id: projects.select(:id))
      @issues = @issues.where(project_id: project.id) if project
      if search.present?
        pattern = "%#{Issue.sanitize_sql_like(search.downcase, '!')}%"
        @issues = @issues.where("LOWER(issues.subject) LIKE ? ESCAPE '!'", pattern)
      end
    end

    def rounds(tab)
      issues = tab == 'waiting' ? @issues.open : @issues
      scope = ApprovalRound.where(issue_id: issues.select(:id))
      return scope if tab == 'history'

      scope = scope.where('approval_rounds.number = (SELECT MAX(r.number) FROM approval_rounds r
                                                    WHERE r.issue_id = approval_rounds.issue_id)')
      case tab
      when 'waiting'
        scope.where(state: 'pending').where(<<~SQL, @user.id)
          EXISTS (SELECT 1 FROM approval_approvers a
                  WHERE a.round_id = approval_rounds.id AND a.state = 'pending' AND a.user_id = ?
                  AND (approval_rounds.mode = 'parallel' OR a.id = (
                    SELECT first_row.id FROM approval_approvers first_row
                    WHERE first_row.round_id = approval_rounds.id AND first_row.state = 'pending'
                    ORDER BY first_row.position, first_row.id LIMIT 1)))
        SQL
      when 'requested' then scope.where(requester_id: @user.id)
      else scope.where(state: tab)
      end
    end

    def list(tab, sort = 'newest')
      scope = rounds(tab)
      ordered = case sort
                when 'oldest' then scope.order(updated_at: :asc, id: :asc)
                when 'issue_desc' then scope.order(issue_id: :desc)
                when 'issue_asc' then scope.order(issue_id: :asc)
                when 'subject' then scope.joins(:issue).order(Issue.arel_table[:subject].asc)
                else scope.order(updated_at: :desc)
                end
      ordered.order(id: :desc).preload(:requester, issue: :project, approvers: :user)
    end
  end
end
