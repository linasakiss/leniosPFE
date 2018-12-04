require 'rails_helper'

describe 'Machines', type: 'request' do
  before do
    @user = create(:user)
    @current_company = @user.companies.first
    host! "#{@current_company.subdomain}.example.com"
    sign_in @user
    @customer = create(:customer)
    @order = create(:order, company_id: @current_company.id, customer_id: @customer.id)
    @production = create(:production, user_id: @user.id, company_id: @current_company.id, order_id: @order.id)
  end

  describe 'Get #index machines' do	
    let!(:user) { create :user}
    it 'returns a succesful response' do
    current_company = user.companies.first
    host! "#{current_company.subdomain}.example.com"
    sign_in user
    get machines_path
    expect(response).to be_successful
   end
  end

  describe 'Get #show machines' do
    let!(:machine) { create :machine }
    let!(:user) { create :user }
    it 'returns a succesful response' do
    current_company = user.companies.first
    machine.company_id = current_company.id
    current_company.machines << machine
    host! "#{current_company.subdomain}.example.com"
    sign_in user
    get machines_path machine.id
    expect(response).to be_successful
	  end
  end
  

  describe 'Get #new Machine ' do
    let!(:user) { create :user }
    it 'returns a succesful response' do
      current_company = user.companies.first
      host! "#{current_company.subdomain}.example.com"
      sign_in user
      get new_machine_path
      expect(response).to be_successful
    end
  end

  describe 'Post #create Machine' do
    let!(:user) { create :user }
    context 'with valid attributes' do
      it 'creates the record in the database' do
        current_company = user.companies.first
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        expect { post machines_path, params: { machine: attributes_for(:machine) }}.to change(Machine, :count).by(1)
      end
    end

    context 'with invalid attributes' do
      it 'do not creates the record in the database' do
        current_company = user.companies.first
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        post machines_path, params: { machine: attributes_for(:machine, company_id: nil, name: nil) }
        expect(response).to render_template(:new)
      end
    end
  end

  describe 'Patch #update Machine' do
    let!(:machine) { create(:machine, name:'SuperMachine')}
    let!(:user) { create :user }
    context 'with valid attributes' do
      it 'updates the record in the database' do
        current_company = user.companies.first
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        machine.company_id = current_company.id
        current_company.machines << machine
        patch machine_path machine, { machine: attributes_for(:machine, name: 'NewSuperMachine')}
        expect(machine.reload.name == 'NewSuperMachine').to be true
      end
    end

    context 'with invalid attributes' do
      it 'do not update the record in the database' do
        current_company = user.companies.first
        host! "#{current_company.subdomain}.example.com"
        sign_in user
        machine.company_id = current_company.id
        current_company.machines << machine
        patch machine_path machine, { machine: attributes_for(:machine, name: nil)}
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'Delete #Destroy machine' do
    let!(:machine) { create :machine }
    let!(:user) { create :user }
    it 'deletes the record from the database' do
      
      current_company = user.companies.first
      host! "#{current_company.subdomain}.example.com"
      sign_in user
      machine.company_id = current_company.id
      current_company.machines << machine
      delete machine_path machine.id
      expect(response).to redirect_to machines_path
    end
  end
end