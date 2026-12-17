# Serves staff photos to signed-in users only. Active Storage's own routes are
# turned off (config.active_storage.draw_routes) because they skip
# authentication and their URLs never expire.
class AvatarsController < ApplicationController
  include Authorization

  def show
    person = Person.kept.find(params[:id])
    return head :not_found unless person.avatar.attached?

    photo = person.avatar.variant(resize_to_fit: [800, 500]).processed
    expires_in 1.hour # private by default, so shared caches won't keep it
    send_data photo.download, type: photo.content_type, disposition: :inline
  end
end
