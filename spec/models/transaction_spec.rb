require 'rails_helper'

RSpec.describe Transaction, type: :model do
	before do
    @user = create(:user)
    @current_company = @user.companies.first
    @warehouse = @current_company.warehouses.create(name: "test", description: "test")
    @product = @current_company.products.create(name: "test")
  end

  context 'validation tests' do 
  	it 'ensures quantity presence' do
  		transaction = Transaction.new(product_id: @product.id, warehouse_id: @warehouse.id, user_id: @user.id, transaction_type: "in").save
  		expect(transaction).to eq(false)
  	end

    it 'ensures transaction type presence' do
      transaction = Transaction.new(quantity: "2", product_id: @product.id, warehouse_id: @warehouse.id, user_id: @user.id).save
      expect(transaction).to eq(false)
    end

  	it 'ensures quantity numeric with incorrect input' do 
  		transaction = Transaction.new(quantity: "a", product_id: @product.id, warehouse_id: @warehouse.id, user_id: @user.id, transaction_type: "in").save
  		expect(transaction).to eq(false)
  	end

    it 'ensures quantity numeric with correct input' do 
      transaction = Transaction.new(quantity: "1", product_id: @product.id, warehouse_id: @warehouse.id, user_id: @user.id, transaction_type: "in").save
      expect(transaction).to eq(true)
    end

    it 'ensures transaction type as in/out' do 
      expect{Transaction.new(transaction_type: "aa", quantity: "1", product_id: @product.id, warehouse_id: @warehouse.id, user_id: @user.id).save}.to raise_error(ArgumentError)
    end
  end
end
