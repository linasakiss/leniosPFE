require 'rails_helper'

RSpec.describe 'Shifts Operators Functions Teams Spec', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machine_with_area
    seed_shift
    seed_function
    seed_operator
    seed_team_resource
    seed_team(team_resource_ids: @team_resource.id)
    seed_area
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production_admin)
      @user.save
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  # create, edit and delete a shift

  it 'enables me to create a shift' do
    visit shifts_path

    within '#shifts-part' do
      click_on 'Ajouter un Poste'

      fill_in 'shift[name]', with: @shift.name
      fill_in 'shift[from]', with: '13:50'
      fill_in 'shift[to]', with: '15:30'

      within '.actions' do
        click_button 'commit'
      end
    end

    within '#shifts-content' do
      expect(page).to have_text(@shift.name)
      expect(page).to have_text('13 : 50')
      expect(page).to have_text('15 : 30')
    end
  end

  it 'enables me to edit a shift' do
    visit edit_shift_path(@shift)

    fill_in 'shift[name]', with: 'shift 2'
    fill_in 'shift[from]', with: '19:50'
    fill_in 'shift[to]', with: '00:00'

    within '.actions' do
      click_button 'commit'
    end

    within '#shifts-content' do
      expect(page).to have_text('shift 2')
      expect(page).to have_text('19 : 50')
      expect(page).to have_text('00 : 00')
    end
  end

  it 'enables me to delete a shift' do
    visit '/shifts'
    accept_alert do
      find("##{dom_id(@shift)}").click
    end

    expect(page).to_not have_text(@shift.name)
  end

  # create, edit and delete a function

  it 'enables me to create a function' do
    visit '/shifts'
    click_on 'Ajouter Fonction / Role'

    fill_in 'function[name]', with: 'Fonction 1'

    click_button 'commit'

    expect(page).to have_content('Fonction 1')
  end

  it 'enables me to edit a function' do
    visit edit_function_path(@function)

    fill_in 'function[name]', with: 'Fonction 2'

    click_button 'commit'

    expect(page).to have_content('Fonction 2')
  end

  it 'enables me to delete a functions' do
    visit '/shifts'
    accept_alert do
      find("##{dom_id(@function)}").click
    end

    expect(page).to_not have_text(@function.name)
  end

  # create, edit and delete an operator

  it 'enables me to create an operator' do
    visit '/operators'
    click_on 'Ajouter un Opérateur'

    fill_in 'operator[full_name]', with: 'Operator 1'
    find('#function-select').select(@function.name)
    fill_in 'operator[number]', with: 'AC58D'

    click_button 'commit'

    expect(page).to have_content('Operator 1')
    expect(page).to have_content(@function.name)
    expect(page).to have_content('AC58D')
  end

  it 'enables me to edit an operator' do
    visit edit_operator_path(@operator)

    fill_in 'operator[full_name]', with: 'Operator 2'
    find('#function-select').select(@function.name)
    fill_in 'operator[number]', with: 'BH70'

    click_button 'commit'

    expect(page).to have_content('Operator 2')
    expect(page).to have_content(@function.name)
    expect(page).to have_content('BH70')
  end

  it 'enables me to delete an operator' do
    visit operators_path(@operator)

    accept_alert do
      click_on 'delete'
    end

    expect(page).to_not have_text(@operator.full_name)
  end

  # error messages, create, edit and delete a team

  it 'displays error messages for invalid inputs' do
    visit '/teams'

    click_on 'Ajouter Équipe'
    click_button 'commit'

    expect(page).to have_content('Nom doit être rempli(e)')
  end

  it 'enables me to create a team' do
    visit new_team_path(@team)

    fill_in 'team[name]', with: 'Team 1'

    find('#shift-select').click
    find('li', text: @shift.name).click

    find('#team_area_id').click
    find('li', text: @area.name).click

    click_button 'commit'

    expect(page).to have_content('Team 1')
    expect(page).to have_content(@shift.name)
    expect(page).to have_content(@area.name)
  end

  it 'enables me to edit a team' do
    visit edit_team_path(@team)

    fill_in 'team[name]', with: 'Team 2'

    find('#shift-select').click
    find('li', text: @shift.name).click

    find('#team_area_id').click
    find('li', text: @area.name).click

    click_button 'commit'

    expect(page).to have_content('Team 2')
    expect(page).to have_content(@shift.name)
    expect(page).to have_content(@area.name)
  end

  it 'enables me to delete a team' do
    visit "/teams/#{@team.id}"

    accept_alert do
      click_on 'delete'
    end

    expect(page).to_not have_text('team[name]')
  end

  # create, edit and delete a team resource

  it 'enables me to create a team resource' do
    visit team_path(@team)
    click_on 'Ajouter une resource'

    find('#function-select').select(@function.name)
    fill_in 'team_resource[number]', with: 259

    click_button 'commit'

    expect(page).to have_content(@function.name)
    expect(page).to have_content(259)
  end

  it 'enables me to edit a team resource' do
    visit edit_team_team_resource_path(@team, @team_resource)

    find('#function-select').select(@function.name)
    fill_in 'team_resource[number]', with: 305

    click_button 'commit'

    expect(page).to have_content(@function.name)
    expect(page).to have_content(305)
  end

  it 'enables me to delete a team resource' do
    visit team_path(@team)

    accept_alert do
      click_on 'delete'
    end

    expect(page).to_not have_text(@function.name)
  end
end
