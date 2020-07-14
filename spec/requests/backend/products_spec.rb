require 'rails_helper'

describe 'Products', type: 'request' do
  include SpecHelpers

  around(:each) do |example|
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  before do
    host! "#{@current_company.subdomain}.lvh.me"
    @product = create(:product, name: 'foo')
  end

  describe 'GET #index' do
    it 'returns a successful response' do
      get products_path
      expect(response).to be_successful
    end
  end

  describe 'GET #show' do
    it 'returns a successful response' do
      get product_path @product
      expect(response).to be_successful
    end
  end

  describe 'GET #new' do
    it 'returns a successful response' do
      get new_product_path
      expect(response).to be_successful
    end
  end

  describe 'GET #edit' do
    it 'returns a successful response' do
      get edit_product_path @product
      expect(response).to be_successful
    end
  end

  describe 'POST #create' do
    context 'with valid attributes' do
      it 'creates the record in the database' do
        Apartment::Tenant.switch(@current_company.subdomain) do
          expect { post products_path, params: { product: attributes_for(:product) } }.to change(Product, :count).by(1)
        end
      end

      it 'redirects to product overview #show' do
        Apartment::Tenant.switch(@current_company.subdomain) do
          post products_path, params: { product: attributes_for(:product) }
          
          expect(response).to redirect_to products_navigator_path(Product.order(id: :desc).first.id)
        end
      end
    end

    context 'with invalid attributes' do
      it 'does not create a record in the database' do
        expect { post products_path, params: { product: attributes_for(:invalid_product) } }.to_not change(Product, :count)
      end

      it 'returns a successful response' do
        post products_path, params: { product: attributes_for(:invalid_product) }
        expect(response).to be_successful
      end
    end
  end

  describe 'PATCH #update' do
    context 'with valid attributes' do
      it 'updates the record in the database' do
        patch product_path @product, params: { product: attributes_for(:product, name: 'example') }
        Apartment::Tenant.switch(@current_company.subdomain) do
          expect(@product.reload.name).to eq 'example'
        end
      end

      it 'redirects to products#show' do
        patch product_path @product, params: { product: attributes_for(:product) }
        expect(response).to redirect_to products_navigator_path(@product)
      end
    end

    context 'with invalid attributes' do
      it 'does not update the record in the database' do
        patch product_path @product, params: { product: attributes_for(:invalid_product) }
        Apartment::Tenant.switch(@current_company.subdomain) do
          expect(@product.reload.name).to eq 'foo'
        end
      end

      it 'renders the edit template' do
        patch product_path @product, params: { product: attributes_for(:invalid_product) }
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'DELETE #destroy' do
    it 'deletes the record from the database' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        expect { delete product_path @product }.to change(Product, :count).by(-1)
      end
    end

    it 'redirects to products#index' do
      delete product_path @product
      expect(response).to redirect_to products_url
    end
  end
end
