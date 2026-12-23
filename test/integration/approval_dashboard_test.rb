# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class ApprovalDashboardTest < Redmine::IntegrationTest
  fixtures :projects, :users, :email_addresses, :members, :member_roles, :roles, :enabled_modules,
           :issue_statuses, :trackers, :projects_trackers, :issues, :enumerations, :workflows,
           :issue_categories, :versions, :journals, :journal_details, :custom_fields, :custom_values,
           :custom_fields_projects, :custom_fields_trackers, :issue_relations, :queries, :attachments

  def setup
    super
    enable_approvals(Project.find(1), locked: [5])
    Role.find(1).add_permission!(:view_approvals)
    Role.find(1).add_permission!(:request_approvals)
    Role.find(2).add_permission!(:view_approvals)
    Approvals::Flow.new(Issue.find(1), User.find(2)).start([3])
  end

  def test_switch_and_filter_are_independent_of_the_panel
    log_user('jsmith', 'jsmith')
    get '/issues/1'
    assert_select '#approval-panel', 1
    assert_select '#approval-switch', Approvals::FORM ? 1 : 0
    assert_equal Approvals::QUERY, IssueQuery.method_defined?(:sql_for_approval_waiting_on_field)
    assert_equal Approvals::FORM, Issue.method_defined?(:approval_switch)
  end

  def test_sequential_and_parallel_inbox
    Member.create!(project_id: 1, user_id: 4, role_ids: [2])
    round = ApprovalRound.latest_for(Issue.find(1))
    round.approvers.create!(user_id: 4, position: 2)
    log_user('rhill', 'foo')
    get '/approvals'
    assert_select 'td.approval', count: 0
    round.update!(mode: 'parallel')
    get '/approvals'
    assert_select 'td.approval', /Robert Hill/
  end

  def test_activity_excludes_private_notes_and_unrelated_journals
    Role.find(2).remove_permission!(:view_private_notes)
    Journal.find(ApprovalActivity.last.journal_id).update_column(:private_notes, true)
    issue = Issue.find(1)
    issue.init_journal(User.find(2), 'Unrelated ticket note')
    issue.save!
    log_user('dlopper', 'foo')
    get '/issues/1'
    assert_select '#approval-panel', 1
    assert_select '.approval-activity', 0
    assert_select '#history', /Unrelated ticket note/
  end

  def test_activity_is_live_and_respects_journal_visibility
    log_user('dlopper', 'foo')
    post '/issues/1/approvals/approve', params: { note: 'Checked on staging' }, xhr: true
    assert_response :success
    assert_includes response.body, 'Checked on staging'
    get '/issues/1'
    assert_select '.approval-activity li', 2
    assert_select '.approval-activity li:first-child', /Checked on staging/
    note = Journal.find(ApprovalActivity.order(:id).last.journal_id)
    note.update_column(:notes, 'Amended decision')
    get '/issues/1'
    assert_select '.approval-activity li:first-child', /Amended decision/
    note.delete
    get '/issues/1'
    assert_select '.approval-activity li', 1
  end

  def test_saved_views_are_personal_and_project_scoped
    log_user('jsmith', 'jsmith')
    post '/approvals/views', params: { name: 'Team', tab: 'requested', columns: %w[subject mode unknown],
                                      sort: 'subject', q: 'recipes', preferred: '1' }
    view = ApprovalView.find_by!(user_id: 2, project_key: 0, name: 'Team')
    assert view.preferred?
    assert_equal %w[subject mode], view.options['columns']
    follow_redirect!
    assert_response :success
    assert_select 'td.approval-mode', 1
    assert_select 'td.approval', 0
    get '/projects/ecookbook/approvals', params: { view_id: view.id }
    assert_response :not_found
    post '/logout'
    log_user('dlopper', 'foo')
    get '/approvals', params: { view_id: view.id }
    assert_response :not_found
    delete "/approvals/views/#{view.id}"
    assert_response :not_found
    assert ApprovalView.exists?(view.id)
  end

  def test_my_page_uses_only_layout_from_the_preferred_view
    user = User.find(3)
    user.pref.my_page_layout = { 'top' => ['approvals_waiting'] }
    user.pref.save!
    log_user('dlopper', 'foo')
    post '/approvals/views', params: { name: 'Personal', tab: 'rejected', q: 'unrelated search',
                                      columns: %w[subject mode], preferred: '1' }
    get '/my/page'
    assert_select '#block-approvals_waiting td.approval-mode', 1
    assert_select '#block-approvals_waiting td.approval', 0
    assert_select '#block-approvals_waiting a[href=?]', '/issues/1'
  end

  def test_saved_project_view_can_be_updated_and_removed
    log_user('jsmith', 'jsmith')
    data = { project_id: 'ecookbook', name: 'Review', sort: 'issue_asc' }
    post '/approvals/views', params: data
    follow_redirect!
    assert_response :success
    assert_select '.approval-views a', text: 'Review'
    post '/approvals/views', params: data.merge(sort: 'oldest')
    views = ApprovalView.where(user_id: 2, project_key: 1)
    assert_equal 1, views.count
    assert_equal 'oldest', views.first.options['sort']
    delete "/approvals/views/#{views.first.id}", params: { project_id: 'ecookbook' }
    assert_redirected_to '/projects/ecookbook/approvals'
    assert_empty views.reload
  end

  def test_project_list_search_and_history
    log_user('jsmith', 'jsmith')
    get '/projects/ecookbook/approvals'
    assert_response :success
    assert_select 'td.approval', /Dave Lopper/
    get '/approvals', params: { tab: 'requested', q: 'no matching subject here' }
    assert_select 'p.nodata'
    post '/issues/1/approvals/cancel', xhr: true
    post '/issues/1/approvals', params: { approver_ids: [3] }, xhr: true
    get '/approvals', params: { tab: 'requested' }
    assert_select 'td.approval', count: 1
    get '/approvals', params: { tab: 'history' }
    assert_select 'td.approval', count: 2
  end

  def test_private_issue_and_disabled_module
    Issue.find(1).update_column(:is_private, true)
    Role.find(2).update!(issues_visibility: 'default')
    log_user('dlopper', 'foo')
    get '/approvals'
    assert_response :success
    assert_select 'td.approval', count: 0
    Project.find(1).disable_module!('approvals')
    get '/projects/ecookbook/approvals'
    assert_response :forbidden
  end

  def test_lock_and_api_decision_without_issue_fields
    issue = Issue.find(1)
    issue.status_id = 5
    assert_not issue.valid?
    assert_match(/Dave Lopper/, issue.errors.full_messages.join)
    with_settings rest_api_enabled: '1' do
      headers = { 'CONTENT_TYPE' => 'application/json',
                  'Authorization' => ActionController::HttpAuthentication::Basic.encode_credentials('dlopper', 'foo') }
      post '/issues/1/approvals/approve.json', params: '{}', headers: headers
      assert_response :success
      assert_equal 'approved', JSON.parse(response.body).dig('approval', 'state')
    end
  end
end
