require 'rails_helper'
describe 'Warehouses', type: 'request' do
  before do
    @user = create(:user)
    @current_company = @user.companies.first
    @warehouse = @current_company.warehouses.create(name: "warehouse01", description: "test")
    host! "#{@current_company.subdomain}.example.com"
    sign_in @user
  end

  describe 'Get #INDEX Warehouses' do
    it 'returns a succesful response' do
      get warehouses_path
      expect(response).to be_successful
    end
  end

  describe 'Get #SHOW warehouse ' do
    let!(:user) { create :user }
    let!(:warehouse) { create :warehouse }
    it 'returns a succesful response ' do
      get warehouses_path create(:warehouse)
      expect(response).to be_successful
    end

    it 'returns a succesful response for transaction show' do
      current_company = user.companies.first
      current_warehouse = warehouse
      current_company.warehouses << current_warehouse
      host! "#{current_company.subdomain}.example.com"
      sign_in user
      get warehouse_path warehouse.id
      expect(warehouse.transactions.new.warehouse_id).to eq warehouse.id
    end

    it 'returns a succesful response for the index transaction ' do
      current_company = user.companies.first
      current_warehouse = warehouse
      current_company.warehouses << current_warehouse
      host! "#{current_company.subdomain}.example.com"
      sign_in user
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
      current_company = user.companies.first
      current_warehouse = warehouse
      current_company.warehouses << current_warehouse
      host! "#{current_company.subdomain}.example.com"
      sign_in user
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
    let!(:user) { create :user }
    let!(:warehouse) { create(:warehouse, name:'initial1', description:'test')}
    context 'with valid attributes' do
      it 'updates the record in the database' do
        current_company = user.companies.first
        current_warehouse = warehouse
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        current_company.warehouses << current_warehouse
        patch warehouse_path warehouse.id, { warehouse: attributes_for(:warehouse, name: 'update', company_id: current_company.id) }
        expect(warehouse.reload.name == 'update').to be true
      end
    end

    context 'with invalid attributes' do
      it ' do not updates the record in the database' do
        current_company = user.companies.first
        current_warehouse = warehouse
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        current_company.warehouses << current_warehouse
        patch warehouse_path warehouse.id, { warehouse: attributes_for(:warehouse, name: nil, company_id: current_company.id) }
        expect(response).to render_template(:edit)
      end

    end

  end


  describe 'Delete #destroy warehouse' do
    let!(:user) { create :user }
    let!(:warehouse) { create :warehouse }
    it'deletes the warehouse from the database' do
      current_company = user.companies.first
      current_warehouse = warehouse
      current_company.warehouses << current_warehouse
      host! "#{current_company.subdomain}.example.com"
      sign_in user
      delete warehouse_path warehouse.id
      expect(response).to redirect_to warehouses_path
    end
 end

end