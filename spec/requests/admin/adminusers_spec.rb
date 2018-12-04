require 'rails_helper'

describe 'Adminusers', type: 'request' do
  before do
    @adminuser = create(:adminuser)
    sign_in @adminuser
  end

  describe 'GET #index' do
    it 'returns a successful response' do
      get admin_dashboard_path
      expect(response).to be_successful
    end
  end

  describe 'GET #BRAINVIEW' do
    it 'returns a successful response' do
      get admin_companies_path
      expect(response).to be_successful
    end
  end

  describe 'GET #COMPANY_TYPES_INDEX' do
    it 'returns a successful response' do
      get admin_company_types_path
      expect(response).to be_successful
    end
  end

  describe 'GET #COMPANY_TYPES_NEW' do
    it 'returns a successful response' do
      get new_admin_company_type_path
      expect(response).to be_successful
    end
  end

  describe 'Get #Company users show by admin' do
    let(:company) { create(:company) }
    let(:user) { create(:user) }
    it 'creates a user for the company' do
      company.employees << user
      get admin_company_user_path(company.id, user.id)
      expect(response).to be_successful
    end
  end

  describe 'Get #Company users new by admin' do
    let(:company) { create(:company) }
    it 'returns a successful response ' do
      get new_admin_company_user_path(company.id)
      expect(response).to be_successful
    end
  end

  describe 'Post company users by admin #create' do
    let(:company) { create(:company) }
    context 'with valid attributes' do
      it 'creates the record in the databes' do
        post admin_company_users_path(company.id), params: { user: attributes_for(:user) }
        expect(company.employees.count).to eq(1)
      end

      it 'redirect_to admin_companies_path' do
        post admin_company_users_path(company.id), params: { user: attributes_for(:user) }
        expect(response).to redirect_to admin_companies_path
      end
    end

    context 'with invalid attributes' do
      it 'does not creates the record in the database' do
        post admin_company_users_path(company.id), params: { user: attributes_for(:user, email: nil) }
        expect(company.employees.count).to eq(0)
      end
    end
  end

  describe 'DElETE user from campanies by admin #destroy' do
    let(:company) { create(:company) }
    let(:user) { create(:user) }
    it 'deletes the user from the company' do
      company.employees << user
      delete admin_company_user_path(company.id, user.id)
      expect(company.employees.count).to eq(0)
    end

    it 'does not delete the user from the company' do
      expect { delete admin_company_user_path(company.id, user.id) }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end

  describe 'PATCH #update  company user by admin' do
    let(:company) { create(:company) }
    let(:user) { create(:user) }
    context 'with valid attributes' do
      it 'updates the user in the company' do
        company.employees << user
        patch admin_company_user_path(company.id, user.id), params: { user: attributes_for(:user, email: 'emailtest@gmail.com') }
        expect(company.employees.first.reload.email).to eq 'emailtest@gmail.com'
      end

      it 'redirects to company show' do
        company.employees << user
        patch admin_company_user_path(company.id, user.id), params: { user: attributes_for(:user, email: 'emailtest@gmail.com') }
        expect(response).to redirect_to admin_company_path(company)
      end
    end

    context 'with invalid attributes' do
      it 'does not update the user in the company' do
        company.employees << user
        patch admin_company_user_path(company.id, user.id), params: { user: attributes_for(:user, email: nil) }
        expect(company.employees.first.reload.email).to_not be_nil
      end

      it 'redirects to edit user' do
        company.employees << user
        patch admin_company_user_path(company, user), params: { user: attributes_for(:user, email: nil, company: @current_company) }
        expect(response).to be_successful
      end
    end
  end

  describe 'find adminuser' do
    it 'returns a true finding' do
    @current_adminuser = Adminuser.first
    expect(@adminuser == @current_adminuser).to be true
    end
  end
end
