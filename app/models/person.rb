# People come from the Who's Who database in Notion (lib/tasks/notion.rake),
# which is the source of truth: someone whose card goes is deleted here too.
class Person < ApplicationRecord
  has_one_attached :avatar

  scope :everyone, -> { with_attached_avatar.joins(:avatar_blob) }
  scope :newbies, -> { everyone.where("joined_date > ?", 1.year.ago) }
  scope :edinburgh, -> { everyone.where(location: "Edinburgh") }
  scope :remote, -> { everyone.where(location: "Remote") }

  def random(scope, seed, position)
    transaction do
      # Postgres seeds must lie in [-1, 1]; bind the value rather than interpolate it.
      self.class.connection.execute(
        self.class.sanitize_sql_array(["SELECT setseed(?)", seed.to_f.clamp(-1.0, 1.0)])
      )

      # Selects the user that is at a pseudo-random position
      # based on the seed
      scope.order('RANDOM()').offset(position).first
    end
  end

  # Deletes the person and their photo, the photo straight away: by default
  # Rails purges it in a background job, which a rake task or migration can
  # exit before running, leaving the file in storage.
  def destroy_with_avatar!
    avatar.purge if avatar.attached?
    destroy!
  end
end
