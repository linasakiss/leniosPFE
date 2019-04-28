require 'rails_helper'

RSpec.describe "Orders board Feature", :type => :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    @customers = []
    @products = []

    2.times { @products << seed_product }
    2.times { @customers << seed_customer }
  end

  it 'enables me to create orders' do

    visit '/orders/new'

    # First Order
    select @customers[0].name, from: 'order_customer_id'
    fill_in 'order_duedate', with: (Time.zone.now + 2.days)
    fill_in 'Note', with: Faker::Company.catch_phrase
    select @products[0].name, from: 'order[workorders_attributes][0][product_id]'
    fill_in 'order[workorders_attributes][0][quantity]', with: 34

    click_on 'Create Order'

    # Expectations by first order
    expect(page).to have_text('Commande a été ajouté avec succèss')
    expect(page).to have_text(@customers[0].name)
    expect(page).to_not have_text(@customers[1].name)
    expect(page).to have_text('0001')
    expect(page).to have_text((Time.zone.now + 2.days).strftime('%d %b').upcase)


    # Second Order

    visit '/orders/new'

    select @customers[1].name, from: 'order_customer_id'
    fill_in 'order_duedate', with: (Time.zone.now + 10.days)
    fill_in 'Note', with: Faker::Company.catch_phrase
    select @products[1].name, from: 'order[workorders_attributes][0][product_id]'
    fill_in 'order[workorders_attributes][0][quantity]', with: 123

    click_on 'Create Order'

    # Expectations by second Order

    expect(page).to have_text('Commande a été ajouté avec succèss')
    expect(page).to have_text(@customers[1].name)
    expect(page).to have_text('0002')
    expect(page).to have_text((Time.zone.now + 10.days).strftime('%d %b').upcase)
  end
end
