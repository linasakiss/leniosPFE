require 'rails_helper'

describe 'Suppliers', type: 'request' do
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

  describe 'Get #index suppliers' do
    it 'returns a succesful response' do
      get suppliers_path
      expect(response).to be_successful
    end
  end

  describe 'Get Show suppliers' do
    let!(:customer) { create :supplier }
    it 'returns a succesful response' do
      get supplier_path customer.id
      expect(response).to be_successful
    end
  end

  describe 'Get new supplier' do
    it 'returns a succesful reponse' do
      get new_supplier_path
      expect(response).to be_successful
    end
  end

  describe 'Post create a new supplier ' do
    context 'with valid attributes' do
      it 'creates the record in the databse' do
        expect { post suppliers_path, params: { supplier: attributes_for(:supplier) } }.to change(Supplier, :count).by(1)
      end
    end

    context 'with invalid attributes' do
      it 'do not create the supplier' do
        post suppliers_path, params: { supplier: attributes_for(:supplier, name: nil) }
        expect(response).to render_template(:new)
      end
    end
  end

  describe 'Patch update supplier' do
    let!(:supplier) { create :supplier, name: 'test' }

    context 'with valid attributes ' do
      it 'updates the record in the database ' do
        patch supplier_path supplier, { supplier: attributes_for(:supplier, name: 'update_succesful') }
        expect(supplier.reload.name == 'update_succesful').to be true
      end
    end
    context 'with invalid attributes ' do
      it 'do not update the record in the databse' do
        patch supplier_path supplier, { supplier: attributes_for(:supplier, name: nil) }
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'Delete destroy supplier' do
    let!(:supplier) { create :supplier }

    it ' delete the supplier from the database' do
      delete supplier_path supplier
      expect(response).to redirect_to suppliers_path
    end
  end
end
