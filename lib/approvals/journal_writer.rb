# frozen_string_literal: true

module Approvals
  module JournalWriter
    # The single journal writer: a note, optionally with attribute changes. Changes are saved
    # with validation; if that fails the note is saved alone with the reason appended. The issue
    # may have been loaded before someone else saved it: on a stale save, reload and try once more.
    # notify: whether Redmine mails its normal "issue updated" for the journal. On for outcomes
    # (rejected, cancelled, final approval), off for the steps our own targeted mails already cover.
    def journal!(round, note, changes = {}, notify: false)
      write_journal(round, note, changes, notify)
    rescue ActiveRecord::StaleObjectError
      issue.reload
      write_journal(round, note, changes, notify)
    end

    private

    def write_journal(round, note, changes, notify)
      issue.clear_journal
      journal = issue.init_journal(user, note)
      journal.notify = notify
      if changes.empty?
        issue.save(validate: false)
      else
        issue.assign_attributes(changes)
        unless issue.save
          reason = issue.errors.full_messages.to_sentence
          issue.reload
          issue.clear_journal
          journal = issue.init_journal(user, "#{note} (#{reason})")
          journal.notify = notify
          issue.save(validate: false)
        end
      end
      round.activities.create!(journal_id: journal.id) if journal.persisted?
      issue.clear_journal
    end
  end
end
