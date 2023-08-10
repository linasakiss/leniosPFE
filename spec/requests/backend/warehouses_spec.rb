require 'rails_helper'
describe 'Warehouses', type: 'request' do
  include SpecHelpers

  around(:each) do |example|
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  before do
    host! "#{@current_company.subdomain}.lvh.me"
    @warehouse = Warehouse.create(name: 'warehouse01', description: 'test')
  end

  describe 'Get #INDEX Warehouses' do
    it 'returns a succesful response' do
      get warehouses_path
      expect(response).to be_successful
    end
  end

  describe 'Get #SHOW warehouse ' do
    let!(:user) { @user }
    let!(:warehouse) { @warehouse }
    it 'returns a succesful response ' do
      get warehouses_path create(:warehouse)
      expect(response).to be_successful
    end

    it 'returns a succesful response for transaction show' do
      get warehouse_path warehouse.id
      expect(warehouse.transactions.new.warehouse_id).to eq warehouse.id
    end

    it 'returns a succesful response for the index transaction ' do
      get warehouse_transactions_path warehouse.id
      expect(response).to be_successful
    end
  end

  describe 'Get #new warehouse' do
    it 'returns a succesful response' do
      get new_warehouse_path
      expect(response).to be_successful
    end
  end

  describe 'Get #EDIT warehouse ' do
    let!(:user) { create :user }
    let!(:warehouse) { create :warehouse }
    it 'returns a succesful response' do
      get edit_warehouse_path warehouse.id
      expect(response).to be_successful
    end
  end

  describe 'Post #create warehouse ' do
    context 'with valid attributes' do
      it 'creates the record in the database' do
        expect { post warehouses_path, params: { warehouse: attributes_for(:warehouse) } }.to change(Warehouse, :count).by(1)
      end
    end

    context 'with invalid attributes' do
      it 'do not create the record in the database' do
        post warehouses_path, params: { warehouse: attributes_for(:warehouse, name: nil) }
        expect(response).to render_template(:new, layout: :backend)
      end
    end
  end

  describe 'Patch #Update warehouse' do
    let!(:warehouse) { create(:warehouse, name: 'initial1', description: 'test') }

    context 'with valid attributes' do
      it 'updates the record in the database' do
        patch warehouse_path warehouse.id, { warehouse: attributes_for(:warehouse, name: 'update') }
        expect(warehouse.reload.name == 'update').to be true
      end
    end

    context 'with invalid attributes' do
      it ' do not updates the record in the database' do
        patch warehouse_path warehouse.id, { warehouse: attributes_for(:warehouse, name: nil) }
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'Delete #destroy warehouse' do
    let(:warehouse) { @warehouse }

    it 'deletes the warehouse from the database' do
      expect { delete warehouse_path warehouse.id }.to change(Warehouse.undeleted_warehouse, :count).by(-1)
      expect(response).to redirect_to warehouses_path
    end
  end
end
