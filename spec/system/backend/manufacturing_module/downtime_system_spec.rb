require 'rails_helper'

RSpec.describe 'Downtime issue management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_machine
    seed_downtime_issue
    host! "http://#{@current_company.subdomain}.lvh.me"
  end
  it 'enables me to create forgery downtime' do
    visit production_board_path
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production)
      @user.save
    end
    click_on 'trending_down'
    fill_in 'downtime[end_datetime]',	with: Time.zone.today
    select @user.full_name, from: 'downtime_user_id'
    find('select[name="downtime[downtime_issue_id]"').select(@downtime_issue.name)
    fill_in 'downtime_note', with: 'After some few hours'
    fill_in 'duration_hours', with: 5
    fill_in 'duration_minutes', with: 45
    click_button 'commit'
    expect(page).to have_text("Temps d'arrêt a été ajouté avec succès")
  end

  it 'enable me to create machine_1 downtime' do
    visit production_board_path
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production)
      @user.save
    end
    click_link 'trending_down'
    fill_in 'downtime[end_datetime]', with: Time.zone.today
    select @user.full_name, from: 'downtime_user_id'
    find('select[name="downtime[downtime_issue_id]"').select(@downtime_issue.name)
    fill_in 'downtime[note]', with: 'We are working on it'
    fill_in 'duration_hours', with: 10
    fill_in 'duration_minutes', with: 30
    click_button 'commit'
    expect(page).to have_text("Temps d'arrêt a été ajouté avec succès")
  end
end
