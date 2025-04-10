require 'rails_helper'

RSpec.describe 'Machine dashboard spec', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machine
    seed_dashboard_panel(machine_id: @machine.id)
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to view machine dashboard page' do
    visit dashboard_machine_path(@machine)

    sleep(1)
    expect(page).to have_text(@dashboard_panel.title)
  end

  it 'enables me to edit machine dashboard' do
    visit edit_machine_dashboard_panel_path(@machine, @dashboard_panel)
    sleep(1)
    fill_in 'dashboard_panel[title]', with: 'New Title'

    find('#cube-3').click
    click_button 'commit'

    expect(page).to have_text('New Title')
    expect(page).to have_text('Panel modifié avec succès')
    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(@dashboard_panel.reload.css_class).to eq('col-span-3')
    end
  end
end
