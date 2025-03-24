require_relative 'boot'

require 'rails/all'

# config/application.rb
require 'apartment/elevators/subdomain' # or 'domain', 'first_subdomain', 'host'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

BIVISION_AVAILABLE_LANGUAGES = %i[fr de en pt]

class Application < Rails::Application
  config.i18n.load_path += Dir[Rails.root.join('config', 'locales', '**', '*.{rb,yml}')]
  I18n.available_locales = BIVISION_AVAILABLE_LANGUAGES
  I18n.default_locale = :fr
  config.i18n.default_locale = :fr

  config.middleware.use Apartment::Elevators::Subdomain
  config.autoload_paths += Dir[Rails.root.join('app', 'models', 'integrated_apps')]

  config.load_defaults 5.0
  config.time_zone = 'Africa/Tunis'

  config.generators do |g|
    g.helper false
    g.assets false

    g.test_framework :rspec,  fixtures: true,
                              view_specs: false,
                              helper_specs: false,
                              routing_specs: false,
                              controller_specs: false,
                              request_specs: true,
                              feature_specs: true

    g.fixture_replacement :factory_BOT, dir: 'spec/factories'
  end

  config.active_job.queue_adapter = :delayed_job

  config.x.host.name = ENV.fetch('HOST_NAME', 'lvh.me:3000')
  config.action_mailer.deliver_later_queue_name = ENV.fetch('DELAYED_JOB_DEFAULT_QUEUE', 'mailer')
  config.action_mailer.delivery_method = :smtp
  config.action_mailer.default_url_options = { host: config.x.host.name }
  config.action_mailer.smtp_settings = {
    address: ENV['SMTP_SERVER_ADDRESS'],
    port: ENV['SMTP_SERVER_PORT'],
    domain: ENV['SMTP_SERVER_DOMAIN'],
    authentication: ENV['SMTP_SERVER_AUTHENTICATION'],
    enable_starttls_auto: ENV.fetch('SMTP_SERVER_ENABLE_STARTTLS_AUTO', 'false') == 'true',
    user_name: ENV['SMTP_SERVER_USER_NAME'],
    password: ENV['SMTP_SERVER_PASSWORD']
  }

  config.after_initialize do
    # to make it wwork with legacy JS
    # use this for turbo-rails version 0.8.2 or later:
    config.assets.precompile -= Turbo::Engine::PRECOMPILE_ASSETS
  end

  config.action_view.annotate_rendered_view_with_filenames = true
end
