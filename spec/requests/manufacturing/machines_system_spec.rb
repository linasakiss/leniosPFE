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

    fill_in 'machine[name]', with: 'machine_voiture'
    fill_in 'machine[description]', with: 'machine_voiture_description'
    click_button 'commit'

    expect(page).to have_text('machine_voiture')
    expect(page).to have_text('machine_voiture_description')
  end

  it 'enables me to edit a machine' do
    visit '/machines'

    click_link @machine.name

    click_link 'edit'

    fill_in 'machine[name]', with: 'machine_avion'
    fill_in 'machine[description]', with: 'machine_avion_description'

    click_button 'commit'

    expect(page).to have_text('machine_avion')
    expect(page).to have_text('machine_avion_description')
  end

  it 'enables me to delete a machine' do
    visit machine_path(@machine)
    click_on 'delete'
    accept_alert

    expect(page).to_not have_text(@machine.name)
  end
end
