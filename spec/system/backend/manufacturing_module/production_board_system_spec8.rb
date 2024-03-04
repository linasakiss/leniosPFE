require 'rails_helper'

RSpec.describe 'Production board Feature', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch!(@current_company.subdomain)
    @user.add_role(:production_admin)
    seed_product
    seed_bom(product: @product)
    seed_customer
    seed_machine
    seed_area
    seed_function
    seed_operator
    seed_shift
    seed_operator_allocation
    seed_order(@customer)
    @order.workorders.create(product: @product, quantity: 1298, user_id: @user.id)
    @order.workorders.create(product: @product, quantity: 2020, user_id: @user.id, machine_id: @machine.id)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'prevent users to delete product that has a Transaction' do
    seed_warehouse
    Apartment::Tenant.switch(@current_company.subdomain) do
      Transaction.new(product_id: @product.id, quantity: 588, warehouse_id: @warehouse.id, transactorable_type: 'User', transactorable_id: @user.id, transaction_type: 'in').save
      @order.workorders.destroy_all
    end

    visit products_path
    sign_in @user
    Apartment::Tenant.switch! @current_company.subdomain
    @user.add_role(:administrator)
    click_on 'delete', wait: 3
    accept_alert

    expect(page).to have_text("Vous ne pouvez pas supprimer l'enregistrement parce que les mouvement de stock dépendants existent")
  end
end
