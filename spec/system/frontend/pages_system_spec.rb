require 'rails_helper'

RSpec.describe 'Frontend Pages Feature', type: :system do
  before do
    Capybara.app_host = 'http://lvh.me'
  end

  it 'enable me to view Homepage' do
    visit '/'

    expect(page).to have_text('GPAO / MES')
    expect(page).to have_link('Essayer Leanios')
  end

  it 'enable me to view Who we are page' do
    visit who_are_we_path(locale: :fr)

    expect(page).to have_text('Our mission is to democratize digital transformation among businesses and to reduce the productivity gap between SMEs and large companies')
  end
end
