require 'rails_helper'

RSpec.describe 'Smart Planner System Spec', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in

    @products = Array.new(3) { seed_product }
    @machines = Array.new(2) { seed_machine }

    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to add demand' do
    visit smart_planner_index_path

    within id: "demand-#{dom_id(@products.first)}" do
      find('.collapsible-header').click
      sleep(0.7)
      click_on 'Ajouter demande'
      sleep(1.5)

      # expect week number is displayed
      expect(page).to have_text(Time.zone.now.strftime('%U').to_i)

      fill_in 'demand_line_item[quantity]', with: '1200'
      click_on 'Ajouter demande'
      sleep(0.7)

      Apartment::Tenant.switch(@current_company.subdomain) do
        expect(DemandLineItem.count).to eq(2) # Expect two demand line items were added
        expect(DemandLineItem.last.quantity).to eq(1200) # Expect demand quantity to be persisted
        expect(DemandLineItem.last.duedate.strftime('%F')).to eq((Time.zone.now + 2.days).strftime('%F'))
      end
    end
  end

  it 'enables me to plan workorders' do
    visit smart_planner_index_path

    within id: "plan-#{dom_id(@products.first)}" do
      find('.add-workorder').click
      sleep(1)

      # expect week number is displayed
      expect(page).to have_text(Time.zone.now.strftime('%U').to_i)

      fill_in 'workorder[quantity]', with: '220'

      find('.add-workorder').click
      sleep(1.6)

      Apartment::Tenant.switch(@current_company.subdomain) do
        expect(Workorder.count).to eq(2) # Expect two demand line items were added
        expect(Workorder.last.quantity).to eq(220) # Expect demand quantity to be persisted
        expect(Workorder.last.order.duedate.strftime('%F')).to eq((Time.zone.now + 1.day).strftime('%F'))
      end
    end
  end
end
