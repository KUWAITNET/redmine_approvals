# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class ApprovalStatusGuardTest < Redmine::IntegrationTest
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
    @issue = Issue.find(1)
    Approvals::Flow.new(@issue, User.find(2)).start([3])
  end

  def test_closing_original_skips_only_protected_duplicates
    original = Issue.generate!(project_id: 1, tracker_id: 1)
    other = Issue.generate!(project_id: 1, tracker_id: 1)
    [@issue, other].each do |duplicate|
      IssueRelation.create!(issue_from: duplicate, issue_to: original, relation_type: IssueRelation::TYPE_DUPLICATES)
    end

    with_settings close_duplicate_issues: '1' do
      original.reload.update!(status_id: 5)
    end
    assert original.reload.closed?
    assert other.reload.closed?
    assert_equal 1, @issue.reload.status_id
    assert_equal 'pending', ApprovalRound.latest_for(@issue).state
  end

  def test_skipped_validation_cannot_close_a_rejected_round
    Approvals::Flow.new(@issue, User.find(3)).reject('Please revise')
    assert_not @issue.reload.update_attribute(:status_id, 5)
    assert_match(/John Smith/, @issue.errors.full_messages.join)
    assert_equal 1, @issue.reload.status_id
  end

  def test_unlocked_and_cancelled_transitions_still_work
    assert @issue.reload.update_attribute(:status_id, 2)
    Approvals::Flow.new(@issue, User.find(2)).cancel
    assert @issue.reload.update_attribute(:status_id, 5)
    assert @issue.reload.closed?
  end

  def test_policy_uses_ids_and_ignores_proposed_requests_while_pending
    setting = ApprovalProjectSetting.for(@issue.project)
    blockers = Approvals::Policies::StatusPolicy.blockers(issue_id: @issue.id, status_id: 5, setting: setting) do
      flunk 'a pending round must take precedence'
    end
    assert_equal [3], blockers.map(&:id)
  end
end
