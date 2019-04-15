require 'rails_helper'

RSpec.describe "Warehouse Transactions management", :type => :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    @warehouse = create(:warehouse, company: @current_company)
    @product = create(:product, company: @current_company)
    @warehouse.products << @product
  end

  it 'enables me to create in/out transactions within a warehouse with correct warehouse product count' do
    visit "/warehouses/#{@warehouse.id}"

    # first Inbound Transaction

    click_on 'Entrée en stock'
    fill_in 'product_name', :with => @product.name
    fill_in 'transaction[quantity]', :with => '121'
    fill_in 'transaction[note]', :with => 'inbound transaction test'
    click_button 'Entrée en stock'

    expect(page).to have_text('inbound transaction test')
    expect(page).to have_text('121')

    # Second Inbound Transaction

    click_on 'Entrée en stock'
    fill_in 'product_name', :with => @product.name
    fill_in 'transaction[quantity]', :with => '9'
    fill_in 'transaction[note]', :with => 'inbound transaction test 2'
    click_button 'Entrée en stock'

    expect(page).to have_text('inbound transaction test 2')
    expect(page).to have_text('9') # Transaction quantity
    expect(page).to have_text('130') # Product quantity

    # first Outbound Transaction

    click_on 'Sortie de stock'
    fill_in 'product_name', :with => @product.name
    fill_in 'transaction[quantity]', :with => '30'
    fill_in 'transaction[note]', :with => 'outbound transaction test'
    click_button 'Sortie de stock'

    expect(page).to have_text('outbound transaction test')
    expect(page).to have_text('30') # Transaction quantity
    expect(page).to have_text('100') # Product quantity

    # Second Outbound Transaction

    click_on 'Sortie de stock'
    fill_in 'product_name', :with => @product.name
    fill_in 'transaction[quantity]', :with => '22'
    fill_in 'transaction[note]', :with => 'outbound transaction test 2'
    click_button 'Sortie de stock'

    expect(page).to have_text('outbound transaction test 2')
    expect(page).to have_text('30') # Transaction quantity
    expect(page).to have_text('78') # Product quantity
  end
end
