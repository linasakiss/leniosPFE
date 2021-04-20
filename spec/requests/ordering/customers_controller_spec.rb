require 'rails_helper'

describe 'Customers', type: 'request' do
  include SpecHelpers

  around(:each) do |example|
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  before do
    host! "#{@current_company.subdomain}.lvh.me"
  end

  describe 'Get #index customers' do
    it 'returns a succesful response' do
      get customers_path
      expect(response).to be_successful
    end
  end

  describe 'Get Show customers' do
    let!(:customer) { create :customer }
    it 'returns a succesful response' do
      get customer_path customer.id
      expect(response).to be_successful
    end
  end

  describe 'Get new customer' do
    it 'returns a succesful reponse' do
      get new_customer_path
      expect(response).to be_successful
    end
  end

  describe 'Post create a new customer ' do
    context 'with valid attributes' do
      it 'creates the record in the databse' do
        expect { post customers_path, params: { customer: attributes_for(:customer) } }.to change(Customer, :count).by(1)
      end
    end

    context 'with invalid attributes' do
      it 'do not create the customer' do
        post customers_path, params: { customer: attributes_for(:customer, name: nil) }
        expect(response).to render_template(:new)
      end
    end
  end

  describe 'Patch update customer' do
    let!(:customer) { create :customer, name: 'test' }

    context 'with valid attributes ' do
      it 'updates the record in the database ' do
        patch customer_path customer, { customer: attributes_for(:customer, name: 'update_succesful') }
        expect(customer.reload.name == 'update_succesful').to be true
      end
    end
    context 'with invalid attributes ' do
      it 'do not update the record in the databse' do
        patch customer_path customer, { customer: attributes_for(:customer, name: nil) }
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'Delete destroy customer' do
    let!(:customer) { create :customer }

    it ' delete the customer from the database' do
      delete customer_path customer
      expect(response).to redirect_to customers_path
    end
  end
end
