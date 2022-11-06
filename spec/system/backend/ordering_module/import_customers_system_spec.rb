require 'rails_helper'

RSpec.describe 'import customers', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to import customers  with xlsx format' do
    visit customers_path
    click_link 'Importer Clients'
    sleep(2)

    attach_file('customers_import[file]', 'spec/fixtures/files/test_customers_right.xlsx')

    click_button 'commit'
    sleep(2)

    expect(page).to have_text('Clients ont été importés avec succès')
    expect(page).to have_text('leanios')
    expect(page).to have_text('jaychep')
    expect(page).to have_text('ines@poly.tn')
    expect(page).to have_text('2547201134')
    expect(page).to have_text('mehdi')
  end
end
