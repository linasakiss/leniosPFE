require 'rails_helper'

RSpec.describe 'Users management', type: :system do
  include SpecHelpers

  before do
    setup_admin_account_and_sign_in
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to list active users' do
    @users = []

    2.times { @users << seed_user }
    visit '/users'

    click_link 'Utilisateurs Actifs'

    @users.each do |user|
      expect(page).to have_text(user.email)
      expect(page).to have_text(user.firstname)
      expect(page).to have_text(user.lastname)
    end
  end

  it 'enables me to list pending users' do
    @pending_users = []

    2.times { @pending_users << seed_pending_user }
    visit '/users'

    click_link 'Invitations en Attente'

    @pending_users.each do |user|
      expect(page).to have_text(user.email)
    end
  end

  it 'enables me to accept pending users' do
    user = seed_pending_user

    visit '/users'
    click_link 'Invitations en Attente'
    click_on 'Accepter'

    expect(page).to have_text(user.email)
  end

  it 'enables me to decline pending users', js: true do
    user = seed_pending_user

    visit '/users'
    click_link 'Invitations en Attente'

    accept_alert do
      click_on 'Déclin'
    end

    expect(page).to_not have_text(user.email)
  end

  it 'enables me to create users' do
    visit '/users'
    click_link 'add_circle_outline'

    fill_in 'user[email]', with: 'test@example.com'
    fill_in 'user[firstname]', with: 'testi'
    fill_in 'user[lastname]', with: 'tester'
    fill_in 'user[password]', with: 'test1234'
    fill_in 'user[password_confirmation]', with: 'test1234'
    click_on 'Créer un(e) Utilisateur'

    expect(page).to have_text('test@example.com')
    expect(page).to have_text('testi')
    expect(page).to have_text('tester')
  end

  it 'enables me to edit and sign in users', js: true do
    visit '/users'

    click_link @admin_user.email

    click_link 'edit'

    fill_in 'user[email]', with: 'edited@example.com'
    fill_in 'user[firstname]', with: 'edited'
    fill_in 'user[lastname]', with: 'tester'
    fill_in 'user[password]', with: 'test1234'
    fill_in 'user[password_confirmation]', with: 'test1234'

    within '.actions' do
      click_button 'commit'
    end

    fill_in 'user[email]', with: 'edited@example.com'
    fill_in 'user[password]', with: 'test1234'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('edited@example.com')
    expect(page).to have_text('edited')
    expect(page).to have_text('tester')
  end

  it 'enables me to delete users', js: true do
    user = seed_user

    visit user_path(user)

    accept_alert do
      click_on 'delete'
    end

    expect(page).to_not have_text(user.email)
  end

  it 'enables me to check history', js: true do
    user = seed_user

    visit user_path(user)
    click_on 'history'

    expect(page).to have_text(user.id)
    expect(page).to have_text(user.email)
    expect(page).to have_text(user.firstname)
    expect(page).to have_text(user.lastname)
    expect(page).to have_text('Créée')

    visit user_path(user)
    click_link 'edit'

    fill_in 'user[email]', with: 'edited@example.com'
    fill_in 'user[firstname]', with: 'edited'

    within '.actions' do
      click_button 'commit'
    end

    click_on 'history'

    expect(page).to have_text(user.id)
    expect(page).to have_text('edited@example.com')
    expect(page).to have_text('edited')
    expect(page).to have_text(user.lastname)
    expect(page).to have_text('Créée')
  end

  it 'enables me to check deleted users', js: true do
    user = seed_user

    visit user_path(user)

    accept_alert do
      find('#delete_user').click
    end
    expect(page).to_not have_text(user.email)

    visit '/users'

    click_on 'Deleted users'

    click_on 'history'

    expect(page).to have_text(user.id)
    expect(page).to have_text(user.email)
    expect(page).to have_text(user.firstname)
    expect(page).to have_text(user.lastname)
  end

  it 'enables me to add an avatar', js: true do
    visit '/users'
    click_link @admin_user.email
    find(:xpath, '//*[@name="user[avatar]"]', visible: false, match: :first).set(Rails.root.join('spec', 'fixtures', 'images', 'mehdi.jpg').to_s)
    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(@admin_user.reload.avatar.attached?).to be_truthy
    end
    expect(page).to have_text('Votre image de profil a été actualisée avec succès')
  end

  it 'enables me to check user production_permisions' do
    seed_user
    sign_in @user
    visit production_board_path

    expect(page).to have_text('Permission denied! Administrator or Production Role is required')
  end

  it 'allow me to access production board' do
    seed_production_user
    setup_production_account_and_sign_in
    visit production_board_path

    expect(page).to have_text('Tableau de Production')
  end

  it 'allows me to visit the app path' do
    visit apps_path
    expect(page).to have_text('Aucune Application Trouver')
  end

  it 'forbid me from accessing the app path' do
    seed_user
    sign_in @user
    visit apps_path
    expect(page).to have_text('Permission denied! Administrator Role is required')
  end
end
