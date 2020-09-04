require 'rails_helper'

RSpec.describe 'Machine management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machine
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create a machine' do
    visit '/machines'
    click_link 'add_circle_outline'

    fill_in 'machine[name]', with: 'machine_car'
    fill_in 'machine[description]', with: 'machine_car_description'
    click_button 'commit'

    expect(page).to have_text('machine_car')
    expect(page).to have_text('machine_car_description')
  end

  it 'enables me to edit a machine' do
    visit '/machines'

    click_link @machine.name

    click_link 'edit'

    fill_in 'machine[name]', with: 'machine_plane'
    fill_in 'machine[description]', with: 'machine_plane_description'

    click_button 'commit'

    expect(page).to have_text('machine_plane')
    expect(page).to have_text('machine_plane_description')
  end

  it 'enables me to delete a machine' do
    visit machine_path(@machine)
    click_on 'delete'
    accept_alert

    expect(page).to_not have_text(@machine.name)
  end
end
