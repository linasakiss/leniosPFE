require 'rails_helper'

RSpec.describe 'DowntimeIssue management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_downtime_issue
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create a downtime_issue' do
    visit '/downtime_issues'
    click_link 'add_circle_outline'

    fill_in 'downtime_issue[name]', with: 'categorie_x'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('categorie_x')
  end

  it 'enables me to search downtime' do
    visit downtime_issues_path
    # simulate enter using capybara
    find('#search-form', visible: false).fill_in(with: @downtime_issue.name.to_s).native.send_keys(:return)

    expect(page).to have_text(@downtime_issue.name.to_s)
    expect(page).to_not have_text(@downtime_issue1.name.to_s)
  end

  it 'enables me to edit a downtime_issue' do
    visit '/downtime_issues'

    within "##{dom_id(@downtime_issue)}" do
      click_link 'edit'
    end

    fill_in 'downtime_issue[name]', with: 'categorie_y'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('categorie_y')
  end

  it 'enables me to delete a downtime_issue' do
    visit '/downtime_issues'

    within "##{dom_id(@downtime_issue)}" do
      accept_alert do
        click_link 'delete'
      end
    end

    expect(page).to_not have_text(@downtime_issue.name)
  end
end
