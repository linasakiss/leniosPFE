require 'rails_helper'

RSpec.describe 'import products', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables to describe import users in xlsx format ' do
    visit users_path

    click_link 'upload'

    attach_file('users_import[file]', 'spec/fixtures/files/Import-Users.xlsx')

    sleep(2)

    click_button 'commit'
    find('#roles').click
    check 'Stock', allow_label_click: true
    click_button 'commit'

    sleep(2)
    expect(page).to have_text('Utilisateur mis a jour avec succès')
    expect(page).to have_text('Mark')
    expect(page).to have_text('Test')
  end
end
