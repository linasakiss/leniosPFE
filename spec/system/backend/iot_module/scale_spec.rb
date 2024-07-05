require 'rails_helper'

RSpec.describe 'Scale CRUD', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in

    seed_machine
    seed_scale

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end
  it 'Add Scale without scale_name, scale_url & machine_id', js: true do
    visit scales_path
    click_on 'add_circle'
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('Machine doit exister')
    expect(page).to have_content('Name doit être rempli(e)')
    expect(page).to have_content('Url doit être rempli(e)')
    expect(page).to have_content('Machine doit être rempli(e)')
    expect(page).to have_content("Machine n'est pas un nombre")
  end

  it 'Add scale with scale_name, scale_url & machine_id', js: true do
    visit scales_path
    click_on 'add_circle'
    fill_in 'scale[name]', with: 'scale1'
    fill_in 'scale[url]', with: 'https://faas-fra1-afec6ce7.doserverless.co/api/v1/web/fn-15b50ead-fd78-4feb-a437-8f8bda290039/default/scale_check'
    find('#machine_id', visible: false).click
    find('#machine_id>div>ul>li:nth-child(3)').click
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('scale1')
    expect(page).to have_content('https://faas-fra1-afec6ce7.doserverless.co/api/v1/web/fn-15b50ead-fd78-4feb-a437-8f8bda290039/default/scale_check')
    expect(page).to have_content(@scale.machine_id)
  end

  it 'Edit Scale without scale_name', js: true do
    visit scales_path
    click_on 'Modifier une balance'
    fill_in 'scale[name]', with: ''
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('Name doit être rempli(e)')
  end

  it 'Edit Scale with scale_name, scale_url & machine_id', js: true do
    visit scales_path
    click_on 'Modifier une balance'
    fill_in 'scale[name]', with: 'scale2'
    fill_in 'scale[url]', with: 'https://dummy.loca.lt/api/v1/machines'
    find('#machine_id', visible: false).click
    find('#machine_id>div>ul>li:nth-child(2)').click
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('scale2')
    expect(page).to have_content('https://dummy.loca.lt/api/v1/machines')
    expect(page).to have_content(@scale.machine_id)
  end

  it 'Delete Scale', js: true do
    visit scales_path
    click_on 'Supprimer'
    accept_alert
    expect(page).to have_content('total 0')
  end
end
