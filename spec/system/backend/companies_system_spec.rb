require 'rails_helper'

RSpec.describe 'Company management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to edit the company' do
    visit "/companies/#{@current_company.id}"

    click_link 'edit'

    fill_in 'company[name]', with: 'companyEdited'
    fill_in 'company[description]', with: 'newDescription'
    find('.collapsible-header').click
    fill_in 'company[address]', with: 'turken 123'
    fill_in 'company[email]', with: 'leanios@company.com'
    fill_in 'company[phone_number]', with: '123456789'

    within "##{dom_id(@current_company)}" do
      click_button 'commit'
    end

    expect(page).to have_text('companyEdited')
    expect(page).to have_text('newDescription')
    expect(page).to have_text('turken 123')
  end
end
