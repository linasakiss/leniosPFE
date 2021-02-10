require 'rails_helper'

describe 'Companies', type: 'request' do
  before do
    @adminuser = create(:adminuser)
    sign_in @adminuser
  end

  describe 'GET #Companies index' do
    it 'returns a successful response' do
      get admin_companies_path
      expect(response). to be_successful
    end
  end

  describe 'GET #company new' do
    it 'returns a successful response' do
      get new_admin_company_path
      expect(response).to be_successful
    end
  end

  describe 'GET #Company show' do
    let(:company) { create(:company) }
    it 'returns a successful response' do
      get admin_company_path(company.id)
      expect(response).to be_successful
    end
  end

  describe 'GET #Company edit' do
    let(:company) { create(:company) }
    it 'returns a successful response' do
      get edit_admin_company_path(company.id)
      expect(response).to be_successful
    end
  end

  describe 'Post #create company by admin' do
    context 'with valid attributes' do
      it 'creates the record in the database' do
        expect { post admin_companies_path, params: { company: attributes_for(:company) } }.to change(Company, :count).by(1)
      end

      it 'redirects to company show path' do
        post admin_companies_path, params: { company: attributes_for(:company) }
        expect(response).to redirect_to admin_company_path(Company.last)
        
      end
    end
    context 'with invalid attributes' do
      it 'does not create the record in the database' do
        expect { post admin_companies_path, params: { company: attributes_for(:company, name: nil) } }.to_not change(Company, :count)
      end
    end
  end

  describe 'Patch #update company by admin' do
    let(:company) { create(:company) }
    context 'with valid attributes' do
      it 'updates the record in the database' do
        patch admin_company_path company, params: { company: attributes_for(:company, name: 'updatecompanie', description: 'testdescription') }
        expect(company.reload.name).to eq 'updatecompanie'
        expect(company.reload.description).to eq 'testdescription'
      end
      it 'redirect to admin company show path' do
        company = create(:company)
        patch admin_company_path company, params: { company: attributes_for(:company, name: 'updatecompanie', description: 'testdescription') }
        expect(response).to redirect_to admin_company_path(company)
      end
    end

    context 'with invalid attributes' do
      it 'does not update the record in the database' do
        patch admin_company_path company, params: { company: attributes_for(:company, name: 'updatecompanie', description: 'testdescription') }
        patch admin_company_path company, params: { company: attributes_for(:company, name: nil) }
        expect(company.reload.name).to eq 'updatecompanie'
      end

      it 'renders the edit template' do
        patch admin_company_path company, params: { company: attributes_for(:company, name: nil) }
        expect(response).to render_template(:edit)
      end
    end
  end
end
