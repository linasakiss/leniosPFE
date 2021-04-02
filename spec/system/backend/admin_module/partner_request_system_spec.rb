require 'rails_helper'

RSpec.describe 'Partner Request Feature', type: :system, js: true do
  include SpecHelpers

  before do
    @adminuser = create(:adminuser)
    sign_in @adminuser
  end

  it 'enables Us to see the partner Requests in the admin module' do
    visit frontend_root_path('fr')
    within '.navbar' do
      click_on 'Demander Leanios Maintenant'
    end
    fill_in 'partner_request[company]', with: 'Rspec Company'
    fill_in 'partner_request[full_name]', with: 'Rspec Ruby'
    fill_in 'partner_request[email]', with: 'rspectuto@gmail.com'
    fill_in 'partner_request[telephone]', with: '2161234765'
    check 'agreement-check'
    click_button 'commit'
    expect(page).to have_text('Votre demande a été déposée, Nous vous contacterons bientôt')

    visit admin_partner_requests_path
    expect(page).to have_text('Rspec Company')
    expect(page).to have_text('Rspec Ruby')
    expect(page).to have_text('rspectuto@gmail.com')
    expect(page).to have_text('2161234765')
  end
end
