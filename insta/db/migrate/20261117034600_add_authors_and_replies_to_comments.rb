# frozen_string_literal: true

class AddAuthorsAndRepliesToComments < ActiveRecord::Migration[7.2]
  def change
    change_table :comments, bulk: true do |t|
      t.references :account, foreign_key: true
      t.references :parent_comment, foreign_key: { to_table: :comments }
    end
  end
end
