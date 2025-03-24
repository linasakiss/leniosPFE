require 'rails_helper'

RSpec.describe 'Area Management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_area
    seed_machines
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Enables me to create an Area' do
    visit '/areas'
    click_link 'add_circle_outline'

    fill_in 'area[name]', with: 'My area'
    select @machine.name, from: 'area_machine_ids'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('My area')
    expect(page).to have_text(@machine.name)
  end

  it 'Enables me not to create an Area with an empty name' do
    visit '/areas'
    click_link 'add_circle_outline'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('Nom doit être rempli(e)')
  end

  it 'Enables me to search an Area' do
    seed_areas
    visit '/areas'
    find('#search-form', visible: false).fill_in(with: @area1.name.to_s).native.send_keys(:return)

    expect(page).to have_text(@area1.name.to_s)
    expect(page).to_not have_text(@area2.name.to_s)
  end

  it 'Enables me not to find an unexisting area' do
    seed_areas
    visit '/areas'
    find('#search-form', visible: false).fill_in(with: 'area 5').native.send_keys(:return)

    expect(page).to have_text('Aucune Opération de fabrication / Zone trouvée')
  end

  it 'Enables me to edit an Area' do
    visit '/areas'
    click_link 'edit'

    fill_in 'area[name]', with: @area.name
    select @machine.name, from: 'area_machine_ids'
    select @machine2.name, from: 'area_machine_ids'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text(@area.name)
    expect(page).to have_text(@machine.name)
    expect(page).to have_text(@machine2.name)
  end

  it 'Prevents deletion of an Area with associated machines or teams' do
    seed_machine(area_id: @area.id)
    seed_team(area_id: @area.id)

    visit '/areas'

    accept_alert do
      click_on 'delete'
    end

    expect(page).to have_text('Impossible de supprimer cette zone à laquelle sont associées des machines ou des équipes.')
    expect(page).to have_text(@area.name)
  end

  it 'Allows deletion of an Area with no associated machines or teams' do
    @area = Area.create!(name: 'My Area')

    visit '/areas'

    accept_alert do
      click_on 'delete'
    end

    expect(page).to_not have_text(@area.name)
  end

  it 'Enables me to check area attiributes' do
    seed_machine(area_id: @area.id)
    seed_product
    seed_workorder(machine_id: @machine.id, quantity: 10, product_id: @product.id, status: 'production')
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production_admin)
      @user.save
    end
    sign_in @user
    visit operator_view_path(@machine.id)

    find('#add_production').click

    expect(page).to have_text(@machine.name)
    expect(page).to have_text(@area.name)
    expect(page).to have_text(@product.name)
    expect(page).to have_text('Déchets')
    expect(page).to have_text("Durée Main D'oeuvre")
    expect(page).to have_text('Qté. / Poids Non Conforme')
  end

  it 'Enables me to uncheck an option' do
    seed_machine(area_id: @area.id)
    seed_product
    seed_workorder(machine_id: @machine.id, quantity: 10, product_id: @product.id, status: 'production')
    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(Workorder.last.quantity).to eq(10)
      @user.add_role(:production_admin)
      @user.save
    end
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    visit '/areas'
    click_link 'edit'

    fill_in 'area[name]', with: @area.name
    select @machine.name, from: 'area_machine_ids'
    uncheck 'area_reports_production_global_waste', allow_label_click: true

    within '.actions' do
      click_button 'commit'
    end

    visit operator_view_path(@machine.id)

    find('#add_production').click

    expect(page).to have_text(@machine.name)
    expect(page).to have_text(@area.name)
    expect(page).to have_text(@product.name)

    expect(page).to_not have_text('Déchets')
    expect(page).to have_text("Durée Main D'oeuvre")
    expect(page).to have_text('Qté. / Poids Non Conforme')
  end

  it 'Enables me to transfer a machine and the other area' do
    seed_areas
    seed_machine(area_id: @area1.id)

    visit edit_area_path(@area2)

    fill_in 'area[name]', with: @area2.name
    select @machine.name, from: 'area_machine_ids'

    within '.actions' do
      click_button 'commit'
    end
    expect(page).to have_text(@machine.name)
  end

  it 'Enables me to check the presence of the area in team creation' do
    visit new_team_path
    fill_in 'team[name]', with: 'Team 1'
    find('#team_area_id').click

    expect(page).to have_text(@area.name)
  end
end
