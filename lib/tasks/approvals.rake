# frozen_string_literal: true

namespace :approvals do
  desc 'Send due reminders to approvers who opted in'
  task reminders: :environment do
    ApprovalReminder.run
  end
end
