require 'rails_helper'

RSpec.describe 'Bi quality', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end
  it 'enable me to test bi quality view' do
  end
end
