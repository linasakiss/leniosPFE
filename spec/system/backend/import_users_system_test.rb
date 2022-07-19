require 'rails_helper'

RSpec.describe 'import products', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in

    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables to describe import users in xlsx format ' do
    visit users_path

    click_link 'upload'

    attach_file('users_import[file]', 'spec/fixtures/files/Import-Users.xlsx')

    sleep(2)

    click_button 'commit'
    # To add selection of roles later
    within '#roles' do
      # select 'production', from: 'user[role_ids][]', disabled: true, visible: false
      # select @user.roles, from: 'user[role_ids][]', disabled: true, visible: false
      # find("user[role_ids][]", visible: false).find("option[value='Production']").click
      # select 'production', from: 'user[role_ids][]'
      # find("option[value='1']", text: 'Administarteur', visible: false).select_option
      #   click_button 'commit'

      page.select 'Administarteur', from: 'roles', disabled: true
    end

    # click_button 'commit'

    sleep(2)
    expect(page).to have_text('Utilisateur mis a jour avec succès')
    expect(page).to have_text('Mark')
    expect(page).to have_text('Test')
  end
end
