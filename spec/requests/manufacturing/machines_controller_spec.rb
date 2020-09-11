require 'rails_helper'

describe 'Machines', type: 'request' do
  include SpecHelpers

  around(:each) do |example|
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  before do
    host! "#{@current_company.subdomain}.lvh.me"
    @customer = create(:customer)
    @order = create(:order, customer_id: @customer.id)
    @production = create(:production, user_id: @user.id, order_id: @order.id, duration: 4.0)
  end

  describe 'Get #index machines' do
    let!(:machine) { create :machine }

    it 'returns a succesful response' do
      get machines_path
      expect(response).to be_successful
    end
  end

  describe 'Get #show machines' do
    let!(:machine) { create :machine }

    it 'returns a succesful response' do
      get machines_path machine.id
      expect(response).to be_successful
    end
  end

  describe 'Get #new Machine ' do
    it 'returns a succesful response' do
      get new_machine_path
      expect(response).to be_successful
    end
  end

  describe 'Post #create Machine' do
    context 'with valid attributes' do
      it 'creates the record in the database' do
        expect { post machines_path, params: { machine: attributes_for(:machine) } }.to change(Machine, :count).by(1)
      end
    end

    context 'with invalid attributes' do
      it 'do not creates the record in the database' do
        post machines_path, params: { machine: attributes_for(:machine, company_id: nil, name: nil) }
        expect(response).to render_template(:new)
      end
    end
  end

  describe 'Patch #update Machine' do
    let!(:machine) { create(:machine, name: 'SuperMachine') }

    context 'with valid attributes' do
      it 'updates the record in the database' do
        patch machine_path machine, { machine: attributes_for(:machine, name: 'NewSuperMachine') }
        expect(machine.reload.name == 'NewSuperMachine').to be true
      end
    end

    context 'with invalid attributes' do
      it 'do not update the record in the database' do
        patch machine_path machine, { machine: attributes_for(:machine, name: nil) }
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'Delete #Destroy machine' do
    let!(:machine) { create :machine }

    it 'deletes the record from the database' do
      delete machine_path machine.id
      expect(response).to redirect_to machines_path
    end
  end
end
