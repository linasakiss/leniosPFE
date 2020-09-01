require "rails_helper"

RSpec.describe "Warehouse Products management", type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it "enables me to create products within a warehouse" do
    visit "/warehouses/#{@warehouse.id}"
    click_on "add_circle_outline"

    fill_in "product[name]", with: "My test Product 1"
    fill_in "product[tag_name]", with: "divers"

    check "product[is_final_product]"

    click_button id: "submit-warehouse-product"

    expect(page).to have_text("My test Product 1")
    expect(page).to have_text("Produit Fini")
    expect(page).to_not have_text("Matière Premiere")

    # click_on "delete"
    # accept_alert
    # expect(page).to_not have_text("My test Product 1")

    click_on "add_circle_outline"

    fill_in "product[name]", with: "My test Product 2"
    fill_in "product[tag_name]", with: "divers"

    check "product[is_component]"

    click_button id: "submit-warehouse-product"

    expect(page).to have_text("My test Product 2")
    expect(page).to have_text("Matiere Premiere")
  end

  it 'enables me to delete a product within a warehouse' do
    visit "/warehouses/#{@warehouse.id}"
    click_on 'delete'
    expect(page).to_not have_text(@product.name)   
    expect(page).to have_text("l'article a été détruit avec succès")
  end
end
