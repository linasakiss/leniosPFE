require 'rails_helper'

RSpec.describe 'Machine management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machines
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create a machine' do
    visit '/machines'
    click_link 'add_circle_outline'

    fill_in 'machine[name]', with: 'machine_car'
    fill_in 'machine[description]', with: 'machine_car_description'
    fill_in 'machine[reference]', with: 'MA01'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('machine_car')
    expect(page).to have_text('machine_car_description')
    expect(page).to have_text('MA01')
  end

  it 'enables me to search machines' do
    visit machines_path
    find('#search-form', visible: false).fill_in(with: @machine.name.to_s).native.send_keys(:return)

    expect(page).to have_text(@machine.name.to_s)
    expect(page).to_not have_text(@machine2.name.to_s)
  end

  it 'enables me to edit a machine' do
    visit '/machines'

    click_link @machine.name

    click_link 'edit'

    fill_in 'machine[name]', with: 'machine_plane'
    fill_in 'machine[description]', with: 'machine_plane_description'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('machine_plane')
    expect(page).to have_text('machine_plane_description')
  end

  it 'enables me to delete a machine' do
    visit machine_path(@machine)

    accept_alert do
      click_on 'delete'
    end

    expect(page).to_not have_text(@machine.name)
  end
end
