require 'rails_helper'

describe 'Products', type: 'request' do
  # before(:each) do
  #   company = create(:company)
  #   @request.host = "#{company.subdomain}.example.com"
  # end
  before do
    @user = create(:user)
    @current_company = @user.companies.first
    host! "#{@current_company.subdomain}.example.com"
    sign_in @user
  end

  describe 'GET #index' do
    it 'returns a successful response' do
      get products_path
      expect(response).to be_successful
    end
  end

  describe 'GET #show' do
    it 'returns a successful response' do
      get product_path create(:product, company: @current_company)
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
      get edit_product_path create(:product, company: @current_company)
      expect(response).to be_successful
    end
  end

  describe 'POST #create' do
    context 'with valid attributes' do
      it 'creates the record in the database' do
        expect { post products_path, params: { product: attributes_for(:product) } }.to change(Product, :count).by(1)
      end

      it 'redirects to products#show' do
        post products_path, params: { product: attributes_for(:product) }
        expect(response).to redirect_to product_url(Product.first)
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
    let!(:product) { create(:product, name: 'foo', company: @current_company) }

    context 'with valid attributes' do
      it 'updates the record in the database' do
        patch product_path product, params: { product: attributes_for(:product, name: 'example') }
        expect(product.reload.name).to eq 'example'
      end

      it 'redirects to products#show' do
        patch product_path product, params: { product: attributes_for(:product) }
        expect(response).to redirect_to product
      end
    end

    context 'with invalid attributes' do
      it 'does not update the record in the database' do
        patch product_path product, params: { product: attributes_for(:invalid_product) }
        expect(product.reload.name).to eq 'foo'
      end

      it 'renders the edit template' do
        patch product_path product, params: { product: attributes_for(:invalid_product) }
        expect(response).to render_template(:edit)
      end
    end
  end

  describe 'DELETE #destroy' do
    let!(:product) { create(:product, company: @current_company) }

    it 'deletes the record from the database' do
      expect { delete product_path product }.to change(Product, :count).by(-1)
    end

    it 'redirects to products#index' do
      delete product_path product
      expect(response).to redirect_to products_url
    end
  end
end
