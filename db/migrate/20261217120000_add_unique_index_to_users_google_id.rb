class AddUniqueIndexToUsersGoogleId < ActiveRecord::Migration[8.1]
  def change
    change_column_null :users, :google_id, false
    add_index :users, :google_id, unique: true
  end
end
