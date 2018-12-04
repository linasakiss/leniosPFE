require 'rails_helper'

describe 'Company_type', type: 'request' do
  before do
    @adminuser = create(:adminuser)
    sign_in @adminuser
    @company = create(:company)
  end

  describe 'Get company type #index' do
    it 'returns a successful response' do
      get admin_company_types_path
      expect(response).to be_successful
    end
  end

  describe 'Get company type #show' do
    it 'returns a successful response' do
      get admin_company_types_path create(:company_type)
      expect(response).to be_successful
    end
  end

  describe 'Get company type #new' do
    it 'returns a successful response ' do
      get new_admin_company_type_path
      expect(response).to be_successful
    end
  end

  describe 'Get company type #edit' do
    it 'returns a successful response' do
      get edit_admin_company_path(@company.id)
      expect(response).to be_successful
    end
  end

  describe 'Post company type #create' do
    context 'with valid attributes' do
      it 'creates the record in the database' do
        expect { post admin_company_types_path, params: { company_type: attributes_for(:company_type) } }.to change(CompanyType, :count).by(1)
      end

      it 'redirects to all companies type' do
        post admin_company_types_path , params: { company_type: attributes_for(:company_type) }
        expect(response).to redirect_to admin_company_types_path
      end
    end

    context 'with invalid attributes' do
      it 'does not create a record in the database' do
        expect { post admin_company_types_path, params: { company_type: attributes_for(:company_type, name: nil) } }.to_not change(CompanyType, :count)
      end
    end
  end

  describe 'Patch company type #update' do
    context 'with valid attributes' do
      let(:company_type) { create(:company_type) }
      it 'updates the record in the database' do
        patch admin_company_type_path company_type.id, { company_type: attributes_for(:company_type, name: 'test1') }
        expect(company_type.reload.name).to eq 'test1'
      end

      it 'redirects to companies type' do
        patch admin_company_type_path company_type.id, { company_type: attributes_for(:company_type) }
        expect(response).to redirect_to admin_company_types_path
      end
    end

    context 'with invalid attributes' do
      it 'does not update the record in the database' do
        @company_type = create(:company_type)
        expect { patch admin_company_type_path @company_type.id, { company_type: attributes_for(:company_type, name: nil)} }.to_not change(CompanyType, :count)
      end
    end
  end

end
