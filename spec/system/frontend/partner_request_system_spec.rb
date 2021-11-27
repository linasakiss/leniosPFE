require 'rails_helper'

RSpec.describe 'Partner Request Feature', type: :system, js: true do
  include SpecHelpers

  xit 'enable me to make a partner request ' do
    visit '/'
    within 'nav' do
      click_link 'Essayer Leanios'
    end
    fill_in 'partner_request[company]', with: 'Rspec Company'
    fill_in 'partner_request[full_name]', with: 'M.Rspec'
    fill_in 'partner_request[email]', with: 'rspec@gmail.com'
    fill_in 'partner_request[telephone]', with: '12345678'
    check 'agreement-check'
    click_button 'Envoyer'
    expect(page).to have_text('Votre demande a été déposée, Nous vous contacterons bientôt')
  end
end
