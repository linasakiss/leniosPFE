require 'rails_helper'

RSpec.describe 'Allocated product', type: :system do
  include SpecHelpers

  def create_batches
    Apartment::Tenant.switch(@current_company.subdomain) do
      # Batch 1
      @tp1 = create(:inbound_transaction, product: @association1.component, quantity: 1000, warehouse: @warehouse).tap do |transaction|
        transaction.update_column(:batch_id, create(:batch, product: transaction.product, quantity: transaction.quantity).id)
      end
    end
  end

  before do
    setup_account_and_sign_in

    seed_product
    seed_packaging(product: @product)
    @workorder = seed_workorder(product_id: @product.id)

    seed_warehouse
    seed_warehouse_products
    @components = Array.new(2) { |index| create(:raw_material, name: "component-#{index + 1}") }

    @association1 = seed_association(bom: @workorder.product.default_bom, component_id: @components.first.id, final_product_id: @product.id, proportion: 2, wastable: false, variable_consumption: false, unit: 'pcs')
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Allocated product without scale', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    create_batches
    visit production_board_path(@workorder)

    click_on 'airplay'
    click_on 'play_arrow'
    click_on 'assignment'
    click_on 'next'

    find("#checkbox_id-#{@association1.component.id}").click
    fill_in 'allocated_product[quantity]', with: 500
    click_button 'Allouer' # Allocate Batch 1
    sleep(0.5)
  end
end
