# frozen_string_literal: true

class AddApprovalReminders < ActiveRecord::Migration[6.1]
  def change
    create_table :approval_reminders do |t|
      t.integer :user_id, null: false, index: { unique: true }
      t.integer :hours, null: false, default: 0
      t.timestamps
    end
    add_column :approval_approvers, :last_notice_at, :datetime
    add_index :approval_approvers, %i[user_id state]
  end
end
