require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Fieldtrack
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # The business works in one time zone. Times are stored in UTC and shown
    # in this zone.
    config.time_zone = ENV.fetch("BUSINESS_TIME_ZONE", "America/Toronto")

    # Shown to customers on the public tracking page.
    config.x.business_name = ENV.fetch("BUSINESS_NAME", "FieldTrack Home Services")
    config.x.business_phone = ENV.fetch("BUSINESS_PHONE", "(519) 555-0100")

    # Lists the seeded demo accounts on the sign-in page. On by default in
    # development only.
    config.x.demo_mode = ENV.fetch("DEMO_MODE", Rails.env.development? ? "1" : "0") == "1"

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
