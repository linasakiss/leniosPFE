require 'rails_helper'

RSpec.describe 'Boms', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      seed_product
      @bom = @product.boms.first
      Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
    end
  end

  it 'enables me to see status Boms active default' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit "/products/#{@product.id}"
    click_on 'Nomenclature'

    find('#bom_id').select @bom.name

    click_on 'Passer au Brouillon'

    expect(@bom.status).to eq('active_default')
    expect(page).to have_text('Brouillon')
  end

  it 'enables me to see status Boms draft ' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    @bom.update(status: :draft)
    visit "/products/#{@product.id}"
    click_on 'Nomenclature'

    find('#bom_id').select @bom.name

    click_on 'Activer Nomenclature'

    expect(@bom.status).to eq('draft')
    expect(page).to have_text('Active')
  end

  it 'enables me to see status Boms active ' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    @bom.update(status: :active)
    visit "/products/#{@product.id}"
    click_on 'Nomenclature'

    find('#bom_id').select @bom.name

    click_on 'Mettre Nomenclature par Défault'

    expect(@bom.status).to eq('active')
    expect(page).to have_text('Nomenclature par défaut')
  end
end
