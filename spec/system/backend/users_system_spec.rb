require 'rails_helper'

RSpec.describe 'Users management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create users' do
    visit '/users'
    click_link 'add_circle_outline'

    fill_in 'Email', with: 'test@example.com'
    fill_in 'user_firstname', with: 'testi'
    fill_in 'user_lastname', with: 'tester'
    fill_in 'user_password', with: 'test1234'
    fill_in 'user_password_confirmation', with: 'test1234'
    click_button 'Create User'

    expect(page).to have_text('test@example.com')
    expect(page).to have_text('testi')
    expect(page).to have_text('tester')
  end

  it 'enables me to edit and sign in users' do
    visit '/users'

    click_link @user.email

    click_link 'edit'

    fill_in 'Email', with: 'edited@example.com'
    fill_in 'user_firstname', with: 'edited'
    fill_in 'user_lastname', with: 'tester'
    fill_in 'user_password', with: 'test1234'
    fill_in 'user_password_confirmation', with: 'test1234'
    click_button 'Update User'

    fill_in 'Email', with: 'edited@example.com'
    fill_in 'Password', with: 'test1234'
    click_button 'Log in'

    expect(page).to have_text('edited@example.com')
    expect(page).to have_text('edited')
    expect(page).to have_text('tester')
  end

  it 'enables me to delete users' do
    user = seed_user

    visit user_path(user)
    click_on 'delete'
    accept_alert

    expect(page).to_not have_text(user.email)
  end
end
