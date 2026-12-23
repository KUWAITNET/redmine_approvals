# frozen_string_literal: true

class AddApprovalActivityAndViews < ActiveRecord::Migration[6.1]
  def change
    create_table :approval_activities do |t|
      t.integer :round_id, null: false
      t.integer :journal_id, null: false
    end

    add_index :approval_activities, :round_id
    add_index :approval_activities, :journal_id, unique: true

    create_table :approval_views do |t|
      t.integer :user_id, null: false
      t.integer :project_key, null: false, default: 0
      t.string :name, limit: 80, null: false
      t.text :options, null: false
      t.boolean :preferred, default: false, null: false
    end
    add_index :approval_views, %i[user_id project_key name], unique: true
  end
end
