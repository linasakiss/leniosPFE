require 'rails_helper'
RSpec.describe 'customized titles BI module', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  xit 'customized titles BI module' do
    visit bi_path

    find(:xpath, '(//a[@id="edit-icon"])[1]', visible: :all).click
    fill_in 'company[orders_title]', with: 'Order'
    find('#validate').click

    find(:xpath, '(//a[@id="edit-icon"])[5]', visible: :all).click
    fill_in 'company[monthly_goal_rate]', with: 'Goal'
    find('#validate').click

    expect(page).to have_content('Order')
    expect(page).to have_content('Goal')
  end
end
