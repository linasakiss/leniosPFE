require 'rails_helper'

RSpec.describe 'Machine show page', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machine
    @user.add_role(:production_admin)
    @products = Array.new(2) { seed_product }

    @production = seed_production(user_id: @user.id, machine: @machine, product: @products[0], date: Time.zone.now - 7.days, quantity: 100, total_weight: 50, duration: 2.0)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to view productions in machine show page' do
    # visit machine_path(@machine.id)
    visit machines_path
    click_on @machine.name

    sleep(1)
    within '.prod' do
      # expect(page).to have_text(@product.name)
      expect(page).to_not have_text('100') # qty
      expect(page).to_not have_text('50') # weight
      expect(page).to_not have_text('2.0') # Duration
    end

    fill_in 'since', with: Time.zone.now - 7.days
    fill_in 'till', with: Time.zone.now

    sleep(1)
    within '.prod' do
      # expect(page).to have_text(@product.name)
      expect(page).to have_text('100') # qty
      expect(page).to have_text('50') # weight
      expect(page).to have_text('2.0') # Duration
    end
  end
end
