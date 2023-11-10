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

  describe 'GET #ADMINUSERS_INDEX' do
    it 'returns a successful response' do
      get admin_adminusers_path
      expect(response).to be_successful
    end
  end

  describe 'GET #ADMINUSERS_NEW' do
    it 'returns a successful response' do
      get new_admin_adminuser_path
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
      it 'creates the record in the database' do
        post admin_company_users_path(company.id), params: { user: attributes_for(:user) }
        Apartment::Tenant.switch(company.subdomain) do
          expect(User.undeleted_user.count).to eq(1)
        end
      end

      it 'redirect_to admin_company_user_path' do
        post admin_company_users_path(company.id), params: { user: attributes_for(:user) }
        Apartment::Tenant.switch(company.subdomain) do
          expect(response).to redirect_to admin_company_user_path(company.id, User.last.id)
        end
      end
    end

    context 'with invalid attributes' do
      it 'does not creates the record in the database' do
        post admin_company_users_path(company.id), params: { user: attributes_for(:user, email: nil) }
        Apartment::Tenant.switch(company.subdomain) do
          expect(User.undeleted_user.count).to eq(0)
        end
      end
    end
  end

  describe 'DELETE user from campanies by admin #destroy' do
    let!(:company) { create(:company) }

    before do
      Apartment::Tenant.switch(company.subdomain) do
        @user = create(:user)
      end
    end

    it 'deletes the user from the company' do
      delete admin_company_user_path(company.id, @user.id)
      expect(User.undeleted_user.count).to eq(0)
    end
  end

  describe 'PATCH #update  company user by admin' do
    let(:company) { create(:company) }
    before do
      Apartment::Tenant.switch(company.subdomain) do
        @user = create(:user)
      end
    end

    context 'with valid attributes' do
      it 'updates the user in the company' do
        patch admin_company_user_path(company.id, @user.id), params: { user: attributes_for(:user, email: 'emailtest@gmail.com') }
        Apartment::Tenant.switch(company.subdomain) do
          expect(User.undeleted_user.first.reload.email).to eq 'emailtest@gmail.com'
        end
      end

      it 'redirects to company user show' do
        patch admin_company_user_path(company.id, @user.id), params: { user: attributes_for(:user, email: 'emailtest@gmail.com') }
        Apartment::Tenant.switch(company.subdomain) do
          expect(response).to redirect_to admin_company_user_path(company.id, User.undeleted_user.last.id)
        end
      end
    end
  end

  describe 'find adminuser' do
    it 'returns a true finding' do
      @current_adminuser = Adminuser.first
      expect(@adminuser == @current_adminuser).to be true
    end
  end

  describe 'Post adminusers by admin #create' do
    context 'with valid attributes' do
      it 'creates the record in the database' do
        $count = Adminuser.count
        post admin_adminusers_path(@adminuser.id), params: { adminuser: attributes_for(:adminuser) }
        $count += 1
        expect(Adminuser.count).to eq($count)
      end

      it 'redirect_to adminusers_index' do
        post admin_adminusers_path(@adminuser.id), params: { adminuser: attributes_for(:adminuser) }
        expect(response).to redirect_to admin_adminusers_path
      end
    end

    context 'with invalid attributes' do
      it 'does not creates the record in the database' do
        $count = Adminuser.count
        post admin_adminusers_path(@adminuser.id), params: { adminuser: attributes_for(:adminuser, email: nil) }
        expect(Adminuser.count).to eq($count)
      end
    end
  end

  describe 'DELETE adminuser #destroy' do
    it 'deletes the adminuser by admin' do
      count = Adminuser.count
      delete admin_adminuser_path(@adminuser.id)
      count -= 1
      expect(Adminuser.count).to eq(count)
    end
  end

  describe 'PATCH #update  adminuser  by admin' do
    context 'with valid attributes' do
      it 'updates the adminuser ' do
        patch admin_adminuser_path(@adminuser.id), params: { adminuser: attributes_for(:adminuser, email: 'emailtest@gmail.com') }
        expect(Adminuser.first.reload.email).to eq 'emailtest@gmail.com'
      end

      it 'redirects to company user show' do
        patch admin_adminuser_path(@adminuser.id), params: { adminuser: attributes_for(:adminuser, email: 'emailtest@gmail.com') }
        expect(response).to redirect_to admin_adminuser_path(@adminuser.id)
      end
    end
  end
end
