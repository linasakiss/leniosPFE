require 'rails_helper'

RSpec.describe 'Bi machines', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    seed_machine
    @downtimes = Array.new(3) { seed_downtime(machine: @machine) }
    @products = Array.new(2) { seed_product }
    @production_today1 = seed_production(user_id: @user.id, machine: @machine, product: @products[0], quantity: 1000, duration: 2.0)
    @production_today2 = seed_production(user_id: @user.id, machine: @machine, product: @products[1], quantity: 500, duration: 2.0)

    @production_yesterday1 = seed_production(user_id: @user.id, machine: @machine, product: @products[0], quantity: 500, date: (Time.zone.now - 1.day), duration: 1.0)
    @production_yesterday2 = seed_production(user_id: @user.id, machine: @machine, product: @products[1], quantity: 400, date: (Time.zone.now - 1.day), duration: 1.0)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enable me to test bi machines view' do
    visit bi_manufacturing_machines_path

    # visit machine_path(@machine.id)
    # sleep(10)

    # fill_in 'since', with: Time.zone.today.strftime('%F')
    # fill_in 'till', with: Time.zone.today.strftime('%F')

    within '.total' do
      expect(page).to have_text('1 500')
      expect(page).to have_text(float_to_human_readable_duration(@production_today1.duration + @production_today2.duration))
      expect(page).to have_text(float_to_human_readable_duration(@production_today1.labor_time + @production_today2.labor_time))
      expect(page).to have_text(float_to_human_readable_duration(@machine.downtimes.sum(:duration)))
    end

    # click_button 'compare', visible: false
    find('.compare-fields-trigger').click
    # find(".compare-fields, visible:false").fill_in('compared_since', with: Time.zone.now - 1.day)
    # find(".compare-fields, visible:false").fill_in('compared_till', with: Time.zone.now - 1.day)

    fill_in 'compared_since', with: Time.zone.now - 1.day
    fill_in 'compared_till', with: Time.zone.now - 1.day

    find('.compare-fields-trigger').click

    within '.total' do
      # expect(@production.quantity).to eq(bi_percentage_change(900))
      expect(page).to have_text('1 500 66.7%')
      expect(page).to have_text('2 h 0 m')
      expect(page).to have_text('100.0%')
    end
  end

  xit 'enable me to show downtime details in machine/ligne downtimes' do
    seed_downtime(machine: @machine)
    visit bi_manufacturing_machines_path
    fill_in 'since', with: Time.zone.now - 1.day
    fill_in 'till', with: Time.zone.now + 1.day
    # within "#col s12" do
    # lots of other checks...
    find(@downtimes.first.downtime_issue.name, visible: false)
    expect(page).to have_text("Type d\'arrêt")

    # end
  end
end
