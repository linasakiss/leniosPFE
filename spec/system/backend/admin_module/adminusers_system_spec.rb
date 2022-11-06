require 'rails_helper'

RSpec.describe 'Adminusers management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_adminuser
    sign_in @adminuser
    Capybara.app_host = 'http://lvh.me'
  end

  it 'enables me to create an adminuser' do
    visit new_admin_adminuser_path

    fill_in 'adminuser[email]', with: 'test@gmail.com'
    fill_in 'adminuser[lastname]', with: 'test2'
    fill_in 'adminuser[password]', with: 'test1234TEST'
    fill_in 'adminuser[password_confirmation]', with: 'test1234TEST'
    fill_in 'adminuser[firstname]', with: 'test1'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('test@gmail.com')
    expect(page).to have_text('test1')
    expect(page).to have_text('test2')
  end

  it 'enables me to edit an adminuser' do
    visit edit_admin_adminuser_path(@adminuser)

    fill_in 'adminuser[email]', with: 'test@gmail.com'
    fill_in 'adminuser[lastname]', with: 'test2'
    fill_in 'adminuser[firstname]', with: 'test1'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_content('test@gmail.com')
    expect(page).to have_content('test1')
    expect(page).to have_content('test2')
  end

  it 'enables me to delete an adminuser', js: true do
    visit admin_adminuser_path(@adminuser)

    accept_alert do
      click_on 'delete'
    end

    expect(page).to_not have_text(@adminuser.email)
  end

  # it 'enables me to add an avatar' do
  #   visit admin_adminusers_path
  #   click_link @adminuser.email
  #   find(:xpath, '//*[@name="adminuser[avatar]"]', visible: false, match: :first).set(Rails.root.join('spec', 'fixtures', 'images', 'mehdi.jpg').to_s)
  #   expect(@adminuser.avatar).to be_present
  #   expect(page).to have_text('Votre image de profil a été actualisée avec succès')
  # end

  it 'narrows results by an adminuser search', js: true do
    visit admin_adminusers_path

    fill_in :search, with: @adminuser.email

    page.execute_script("$('#search-form').submit()")

    expect(page).to have_text(@adminuser.email)
  end
end
