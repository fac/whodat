require 'notion'

Notion.configure do |config|
  # dig, so the app still boots where credentials can't be read (e.g. CI without
  # the master key); only the Notion rake tasks need the token.
  config.token = Rails.application.credentials.dig(:notion, :internal_integration_secret)
end
