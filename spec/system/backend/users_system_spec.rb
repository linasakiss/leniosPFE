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

    fill_in 'user[email]', with: 'test@example.com'
    fill_in 'user[firstname]', with: 'testi'
    fill_in 'user[lastname]', with: 'tester'
    fill_in 'user[password]', with: 'test1234'
    fill_in 'user[password_confirmation]', with: 'test1234'
    click_button 'commit'

    expect(page).to have_text('test@example.com')
    expect(page).to have_text('testi')
    expect(page).to have_text('tester')
  end

  it 'enables me to edit and sign in users' do
    visit '/users'

    click_link @user.email

    click_link 'edit'

    fill_in 'user[email]', with: 'edited@example.com'
    fill_in 'user[firstname]', with: 'edited'
    fill_in 'user[lastname]', with: 'tester'
    fill_in 'user[password]', with: 'test1234'
    fill_in 'user[password_confirmation]', with: 'test1234'
    click_button 'commit'

    fill_in 'Email', with: 'edited@example.com'
    fill_in 'user_password', with: 'test1234'
    click_button 'commit'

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

  xit 'enables me to add an avatar', :pending => true do
      visit '/users'
      click_link @user.email
      find(:xpath, '//*[@name="user[avatar]"]' , :visible => false , match: :first).set(Rails.root.join('spec', 'fixtures', 'images', 'mehdi.jpg').to_s)
      expect(@user.avatar).to be_present
      expect(page).to have_text('Votre image de profil a été actualisée avec succès')
  end
end
