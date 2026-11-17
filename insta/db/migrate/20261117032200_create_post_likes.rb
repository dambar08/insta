# frozen_string_literal: true

class CreatePostLikes < ActiveRecord::Migration[7.2]
  def change
    create_table :post_likes do |t|
      t.references :account, null: false, foreign_key: true
      t.references :post, null: false, foreign_key: true

      t.timestamps
    end

    add_index :post_likes, [:account_id, :post_id], unique: true
    add_column :posts, :likes_count, :integer, default: 0, null: false
  end
end
