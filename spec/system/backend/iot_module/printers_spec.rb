require 'rails_helper'

RSpec.describe 'Printers CRUD', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_printer
    seed_printer_warehouse
    seed_machine
    seed_warehouse

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Add Printer without name, url & association', js: true do
    visit printers_path
    click_on 'add_circle'
    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('Printed by doit exister')
    expect(page).to have_content('Name doit être rempli(e)')
  end

  it 'Add printer with name, url & machine_id', js: true do
    visit printers_path
    click_on 'add_circle'
    fill_in 'printer[name]', with: 'printer 1'
    select_materialize('printer-type-input-field', 'api')

    fill_in 'printer[url]', with: 'http://first.example/api/v1/print'

    find('#choice-select').select 'Machine'
    find('#machine_id').select @machine.name

    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('printer 1')
  end

  it 'Add printer with name, url & warehouse_id', js: true do
    visit printers_path
    click_on 'add_circle'
    fill_in 'printer[name]', with: 'printer 2'
    select_materialize('printer-type-input-field', 'api')
    fill_in 'printer[url]', with: 'http://first.example/api/v1/print'

    find('#choice-select').select 'Warehouse'
    find('#warehouse_id').select @warehouse.name

    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('printer 2')
  end

  it 'Edit Printer without name', js: true do
    visit printers_path
    click_on 'Modifier'
    fill_in 'printer[name]', with: ''
    select_materialize('printer-type-input-field', 'api')

    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('Name doit être rempli(e)')
  end

  it 'Edit Printer with name, url & machine_id', js: true do
    visit printers_path
    click_on 'Modifier'
    fill_in 'printer[name]', with: 'printer 2'
    select_materialize('printer-type-input-field', 'api')
    fill_in 'printer[url]', with: 'http://demo.client/api/v1/print'

    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('printer 2')
  end

  it 'Edit Printer with name, url & warehouse_id', js: true do
    visit printers_path
    click_on 'Modifier'
    fill_in 'printer[name]', with: 'printer 3'
    select_materialize('printer-type-input-field', 'api')
    fill_in 'printer[url]', with: 'http://demo.client/api/v1/print'

    find('#choice-select').select 'Warehouse'
    find('#warehouse_id').select @warehouse.name

    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('printer 3')
  end

  it 'Delete Printer', js: true do
    visit printers_path
    click_on 'Supprimer'
    accept_alert
    expect(page).to have_content('total 0')
  end
end
