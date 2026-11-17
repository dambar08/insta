# frozen_string_literal: true

class AddAccountPrivacyAndRelationships < ActiveRecord::Migration[7.2]
  def change
    change_table :accounts, bulk: true do |t|
      t.boolean :private_account, default: false, null: false
      t.text :bio
      t.string :website_url
    end

    create_table :account_mutes do |t|
      t.references :muter, null: false, foreign_key: { to_table: :accounts }
      t.references :muted, null: false, foreign_key: { to_table: :accounts }
      t.timestamps
    end
    add_index :account_mutes, [:muter_id, :muted_id], unique: true
    add_check_constraint :account_mutes, "muter_id <> muted_id", name: "account_mutes_cannot_mute_self"

    create_table :close_friend_memberships do |t|
      t.references :account, null: false, foreign_key: { to_table: :accounts }
      t.references :close_friend, null: false, foreign_key: { to_table: :accounts }
      t.timestamps
    end
    add_index :close_friend_memberships,
      [:account_id, :close_friend_id],
      unique: true,
      name: "index_close_friend_memberships_on_account_and_friend"
    add_check_constraint :close_friend_memberships,
      "account_id <> close_friend_id",
      name: "close_friend_memberships_cannot_add_self"
  end
end
