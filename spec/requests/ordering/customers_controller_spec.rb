require 'rails_helper'

describe 'Customers', type: 'request' do 
 
  describe 'Get #index customers' do
    let!(:user) { create :user}
    it 'returns a succesful response' do
      current_company = user.companies.first
      host! "#{current_company.subdomain}.example.com"
      sign_in user
      get customers_path
      expect(response).to be_successful
    end
  end

  describe 'Get Show customers' do
    let!(:user) { create :user}
    let!(:customer) { create :customer}
    it'returns a succesful response' do
      current_company = user.companies.first
      host! "#{current_company.subdomain}.example.com"
      sign_in user
      customer.company_id = current_company.id
      current_company.customers << customer
      get customer_path customer.id
      expect(response).to be_successful
    end
  end

  describe 'Get new customer' do
    let!(:user) { create :user }
    it 'returns a succesful reponse' do
      current_company = user.companies.first
      host! "#{current_company.subdomain}.example.com"
      sign_in user
      get new_customer_path
      expect(response).to be_successful
    end
  end

  describe 'Post create a new customer ' do
    let!(:user) { create :user }
    context 'with valid attributes' do
      it 'creates the record in the databse' do
        current_company = user.companies.first
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        expect { post customers_path, params: { customer: attributes_for(:customer, company_id: current_company.id) } }.to change(Customer, :count).by(1)
      end
    end

    context 'with invalid attributes' do
      it 'do not create the customer' do
        current_company = user.companies.first
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        post customers_path, params: { customer: attributes_for(:customer, company_id: current_company.id, name: nil) }
        expect(response).to render_template(:new)
      end
    end

  end
  describe 'Patch update customer' do
    let!(:user) { create :user }
    let!(:customer) { create :customer, name: 'test' }
    context 'with valid attributes ' do
      it 'updates the record in the database ' do
        current_company = user.companies.first
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        customer.company_id = current_company.id
        current_company.customers << customer
        patch customer_path customer, { customer: attributes_for(:customer, name: 'update_succesful') }
        expect(customer.reload.name == 'update_succesful').to be true
      end
    end
    context 'with invalid attributes ' do
      it 'do not update the record in the databse' do
        current_company = user.companies.first
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        customer.company_id = current_company.id
        current_company.customers << customer
        patch customer_path customer, { customer: attributes_for(:customer, name: nil) }
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'Delete destroy customer' do
    let!(:user) { create :user }
    let!(:customer) { create :customer }
    it ' delete the customer from the database' do
      current_company = user.companies.first
      host! "#{current_company.subdomain}.example.com"
      sign_in user
      customer.company_id = current_company.id
      current_company.customers << customer
      delete customer_path customer
      expect(response).to redirect_to customers_path
    end
  end

end