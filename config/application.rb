require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Bepack
  class Application < Rails::Application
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
end
