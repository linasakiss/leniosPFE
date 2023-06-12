require 'rails_helper'

RSpec.describe 'sensor crud ', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_sensor
    seed_machine
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end
  it 'Add Sensor without machine_id & sensor_name' do
    visit new_sensor_path
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('Nom doit être rempli(e)')
    expect(page).to have_content('Machine id doit être rempli(e)')
    expect(page).to have_content("Machine id n'est pas un nombre")
  end
  it 'Add Sensor with machine_id & sensor_name' do
    visit new_sensor_path
    fill_in 'sensor[name]', with: 'sensor1'
    fill_in 'sensor[uuid]', with: '5429ca57-c0fc-4fd7-9ab0-dabe75fb5477'
    find('#machine_id', visible: false).click
    find('#machine_id>div>ul>li:nth-child(3)').click
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('sensor1')
    expect(page).to have_content(@sensor.machine_id)
  end
  it 'View Sensor details' do
    visit sensors_path
    click_on 'Voir la details'
    expect(page).to have_content(@sensor.name)
    expect(page).to have_content(@sensor.machine_id)
    expect(page).to have_content(@sensor.uuid)
  end
  it 'edit Sensor details without machine_id & sensor_name' do
    visit sensors_path
    click_on 'Voir la details'
    expect(page).to have_content(@sensor.name)
    expect(page).to have_content(@sensor.machine_id)
    expect(page).to have_content(@sensor.uuid)
    click_on 'edit'
    fill_in 'sensor[name]', with: ''
    fill_in 'sensor[uuid]', with: ''
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('Nom doit être rempli(e)')
  end
  it 'edit Sensor details with machine_id & sensor_name' do
    visit sensors_path
    click_on 'Voir la details'
    expect(page).to have_content(@sensor.name)
    expect(page).to have_content(@sensor.machine_id)
    expect(page).to have_content(@sensor.uuid)
    click_on 'edit'
    fill_in 'sensor[name]', with: 'sensor1'
    fill_in 'sensor[uuid]', with: '5429ca57-c0fc-4fd7-9ab0-dabe75fb5477'
    find('#machine_id', visible: false).click
    find('#machine_id>div>ul>li:nth-child(2)').click
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('sensor1')
    expect(page).to have_content('5429ca57-c0fc-4fd7-9ab0-dabe75fb5477')
    expect(page).to have_content(@sensor.machine_id)
  end
  it 'delete sensor' do
    visit sensors_path
    click_on 'Voir la details'
    expect(page).to have_content(@sensor.name)
    expect(page).to have_content(@sensor.machine_id)
    expect(page).to have_content(@sensor.uuid)
    click_on 'delete'
    accept_alert
    expect(page).to have_content('total 0')
  end
end
