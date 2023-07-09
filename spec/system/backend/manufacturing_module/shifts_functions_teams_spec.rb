require 'rails_helper'

RSpec.describe 'Shifts Operators Functions Teams Spec', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machine_with_area
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production_admin)
      @user.save
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create edit and destroy shifts' do
    # TO DO
  end

  it 'enables me to create edit and destroy functions' do
    # TO DO
  end

  it 'enables me to create edit and destroy operators' do
    # TO DO
  end

  it 'enables me to create edit and destroy teams' do
    # TO DO
  end

  it 'enables me to manage team resources' do
    # TO DO
  end
end
