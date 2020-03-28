require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

BIVISION_AVAILABLE_LANGUAGES = [:de, :fr]

class Application < Rails::Application
  config.i18n.load_path += Dir[Rails.root.join('config', 'locales', '**', '*.{rb,yml}')]
  I18n.available_locales = BIVISION_AVAILABLE_LANGUAGES
  I18n.default_locale = :fr
  config.i18n.default_locale = :fr

  config.load_defaults 5.0
  config.time_zone = 'Casablanca'

  config.generators do |g|
    g.helper false
    g.assets false

    g.test_framework :rspec,  fixtures:         true,
                              view_specs:       false,
                              helper_specs:     false,
                              routing_specs:    false,
                              controller_specs: false,
                              request_specs:    true,
                              feature_specs:    true

    g.fixture_replacement :factory_BOT, dir: 'spec/factories'
  end
end
