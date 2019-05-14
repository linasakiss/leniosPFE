require 'rails_helper'

RSpec.describe 'Frontend Pages Feature', type: :system do
  it 'enable me to view Homepage' do
    visit '/'

    expect(page).to have_text('Business Intelligence Vision Software')
    expect(page).to have_link('Devenez Bivision Beta Partner')
    expect(page).to have_link('Comment nous rejoindre ?')
  end

  it 'enable me to view Who we are page' do
    visit who_are_we_path

    expect(page).to have_text('BiVision Powered By')
  end
end
