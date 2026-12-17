# People used to be soft-deleted (discarded) when their Notion card went.
# Notion is the source of truth and nothing read them back, so delete the
# discarded ones, photos included, then drop the column. The rows go first:
# with the column gone, nothing would keep them out of the game.
class RemoveDiscardedPeople < ActiveRecord::Migration[8.1]
  def up
    discarded = Person.where.not(discarded_at: nil)
    say "Deleting #{discarded.count} discarded people and their photos"
    discarded.find_each(&:destroy_with_avatar!)

    remove_index :people, :discarded_at
    remove_column :people, :discarded_at
  end

  # Brings the column back, but not the deleted people.
  def down
    add_column :people, :discarded_at, :datetime
    add_index :people, :discarded_at
  end
end
