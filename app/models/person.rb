class Person < ApplicationRecord
  include Discard::Model

  has_one_attached :avatar

  scope :everyone, -> { kept.with_attached_avatar.joins(:avatar_blob) }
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
end
