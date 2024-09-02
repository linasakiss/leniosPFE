require 'rails_helper'

RSpec.describe 'Machine show page', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machine
    seed_downtime_issue

    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production_admin)
      @user.save
    end
    # @user.add_role(:production_admin)
    @products = Array.new(2) { seed_product }

    @production = seed_production(user_id: @user.id, machine: @machine, product: @products[0], date: Time.zone.now - 7.days, quantity: 100, total_weight: 50, duration: 2.0)
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to view productions in machine show page' do
    visit machines_path
    click_on @machine.name

    sleep(1)
    within '.prod' do
      expect(page).to_not have_text('100') # qty
      expect(page).to_not have_text('50') # weight
      expect(page).to_not have_text('2 h 0 m') # Duration
    end

    fill_in 'since', with: Time.zone.now - 7.days
    fill_in 'till', with: Time.zone.now

    sleep(1)
    within '.prod' do
      expect(page).to have_text('100') # qty
      expect(page).to have_text('50') # weight
      expect(page).to have_text('2 h 0 m') # Duration
    end
  end

  it 'enables me to see history downtime' do
    seed_downtime(machine: @machine)

    visit machines_path
    click_on @machine.name

    click_link "edit-downtime-#{@downtime.id}"

    fill_in 'downtime[note]', with: 'some edited text'
    fill_in 'duration_hours', with: 2
    fill_in 'duration_minutes', with: 4

    expect(page).to_not have_text('2 h 4 m')

    click_button 'Modifier ce(tte) Temps d’arrêt'

    click_link 'history'

    sleep(20)

    expect(page).to have_text('Mise à jour')
    expect(page).to have_text('some edited text')

    expect(page).to have_text(@user.email)
    expect(page).to have_text(@downtime_issue.id)

    # @formatted_time = Time.zone.now.strftime('%d/%m/%Y %H:%M')
    # expect(page).to have_text(@formatted_time)
  end

  it 'enables me to view deleted downtimes ' do
    seed_downtime(machine: @machine)

    visit machines_path
    click_on @machine.name

    accept_alert do
      click_link 'delete-downtime'
    end

    click_on "Liste des temps d'arrêt supprimés"
    expect(page).to have_text('destroy')

    click_on 'history'

    expect(page).to have_text('Supprimé')
    expect(page).to have_text(@user.email)
    expect(page).to have_text(@downtime_issue.id)

    @formatted_time = Time.zone.now.strftime('%d/%m/%Y %H:%M')
    expect(page).to have_text(@formatted_time)
  end
end
