require 'rails_helper'

RSpec.describe 'Downtime issue management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machines
    seed_downtime_issue
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production_admin)
      @user.save
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create forgery downtime' do
    visit production_board_path
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    within find('.machine-header', match: :first) do
      click_on 'trending_down'
    end
    fill_in 'downtime[end_datetime]',	with: Time.zone.today
    select @user.full_name, from: 'downtime_user_id'
    find('select[name="downtime[downtime_issue_id]"').select(@downtime_issue.name)
    fill_in 'downtime_note', with: 'After some few hours'
    fill_in 'duration_hours', with: 5
    fill_in 'duration_minutes', with: 45

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text("Temps d'arrêt a été ajouté avec succès")
  end

  xit 'enable me to create machine_1 downtime' do
    visit production_board_path
    within find('.machine-header', match: :first) do
      click_link 'trending_down'
    end
    fill_in 'downtime[end_datetime]', with: Time.zone.today
    select @user.full_name, from: 'downtime_user_id'
    find('select[name="downtime[downtime_issue_id]"').select(@downtime_issue.name)
    fill_in 'downtime[note]', with: 'We are working on it'
    fill_in 'duration_hours', with: 10
    fill_in 'duration_minutes', with: 30

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text("Temps d'arrêt a été ajouté avec succès")
  end

  it 'enable me to edit machine_1 downtime' do
    seed_downtime(machine: @machine)

    visit machine_path(@machine.id)

    within '#machine-downtimes' do
      click_link 'edit'
    end

    find('select[name="downtime[downtime_issue_id]"').select(@downtime_issue.name)
    select @user.full_name, from: 'downtime[user_id]'
    wait_for_ajax
    fill_in 'downtime[end_datetime]', with: Time.zone.now
    fill_in 'downtime[note]', with: 'some edited text'
    fill_in 'duration_hours', with: 2
    fill_in 'duration_minutes', with: 4

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text("le Temps d'arrêt a été modifié avec succès")
    expect(page).to have_text('some edited text')
  end

  xit 'enables me to create global downtime' do
    visit production_board_path

    find('#add-gloabal-downtime').click

    select @user.full_name, from: 'downtime[user_id]'
    find('select[name="downtime[downtime_issue_id]"').select(@downtime_issue.name)
    fill_in 'downtime[note]', with: 'notes'
    fill_in 'duration_hours', with: 2
    fill_in 'duration_minutes', with: 5

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text("temps d'arrêt global créer")

    visit machine_path(@machine.id)

    expect(page).to have_text(@downtime_issue.name)

    visit machine_path(@machine2.id)

    expect(page).to have_text(@downtime_issue.name)
  end
end
