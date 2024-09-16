# This file is copied to spec/ when you run 'rails generate rspec:install'

ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../config/environment', __dir__)
# Prevent database truncation if the environment is production
abort('The Rails environment is running in production mode!') if Rails.env.production?
require 'rspec/rails'

require 'spec_helper'
require 'support/factory_bot'
require 'support/devise_spec_helpers'
require 'support/spec_helpers'
require 'support/api_helpers'
require 'support/wait_for_ajax'

# Add additional requires below this line. Rails is not loaded until this point!

# Requires supporting ruby files with custom matchers and macros, etc, in
# spec/support/ and its subdirectories. Files matching `spec/**/*_spec.rb` are
# run as spec files by default. This means that files in spec/support that end
# in _spec.rb will both be required and run as specs, causing the specs to be
# run twice. It is recommended that you do not name files matching this glob to
# end with _spec.rb. You can configure this pattern with the --pattern
# option on the command line or in ~/.rspec, .rspec or `.rspec-local`.
#
# The following line is provided for convenience purposes. It has the downside
# of increasing the boot-up time by auto-requiring all files in the support
# directory. Alternatively, in the individual `*_spec.rb` files, manually
# require only the support files necessary.
#
# Dir[Rails.root.join('spec', 'support', '**', '*.rb')].each { |f| require f }

# Checks for pending migrations and applies them before tests are run.
# If you are not using ActiveRecord, you can remove these lines.
begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  puts e.to_s.strip
  exit 1
end

Webdrivers.cache_time = 0

Capybara.register_driver :custom_selenium_chrome_headless do |app|
  options = Selenium::WebDriver::Chrome::Options.new

  [
    'headless', # Comment this line out, to display the browser
    'window-size=1380x1990',
    'disable-gpu' # https://developers.google.com/web/updates/2017/04/headless-chrome
  ].each { |arg| options.add_argument(arg) }

  driver = Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
  driver.browser.manage.window.maximize
  driver
end

Capybara.default_max_wait_time = 5
Capybara.server = :puma
Capybara.javascript_driver = :selenium
Capybara.configure do |config|
  config.server_port = 9887 + ENV['TEST_ENV_NUMBER'].to_i
end

RSpec.configure do |config|
  # Remove this line if you're not using ActiveRecord or ActiveRecord fixtures
  config.fixture_path = Rails.root.join('/spec/fixtures')

  # show retry status in spec process
  config.verbose_retry = true
  # show exception that triggers a retry if verbose_retry is set to true
  config.display_try_failure_messages = true

  # run retry only on features
  config.around :each, :js do |ex|
    ex.run_with_retry retry: 4
  end

  # callback to be run between retries
  config.retry_callback = proc do |ex|
    # run some additional clean up task - can be filtered by example metadata
    if ex.metadata[:js]
      Capybara.reset!
    end
  end

  # If you're not using ActiveRecord, or you'd prefer not to run each of your
  # examples within a transaction, remove the following line or assign false
  # instead of true.
  config.use_transactional_fixtures = true

  config.infer_spec_type_from_file_location!

  # Filter lines from Rails gems in backtraces.
  config.filter_rails_from_backtrace!

  config.include ActionView::RecordIdentifier
  config.include WaitForAjax, type: :system
  config.include Devise::Test::IntegrationHelpers

  config.before(:each, type: :system) do
    DatabaseCleaner.start
    driven_by :rack_test
  end

  config.append_after(:each) do
    DatabaseCleaner.clean
  end

  config.before(:each, type: :system, js: true) do
    DatabaseCleaner.strategy = :truncation
    driven_by :custom_selenium_chrome_headless
  end

  config.before(:suite) do
    Faker::Name.unique.clear
    Faker::UniqueGenerator.clear
    DatabaseCleaner.strategy = :transaction
    DatabaseCleaner.clean_with(:truncation)
  end

  config.around(:each) do |example|
    Faker::Name.unique.clear
    Faker::UniqueGenerator.clear
    DatabaseCleaner.cleaning do
      Delayed::Worker.delay_jobs = false
      example.run
      Delayed::Worker.delay_jobs = true
    end
  end

  # Optional for formatting output of test suite runs (see comments)
  config.formatter = :documentation
end
