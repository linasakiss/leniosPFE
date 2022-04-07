require 'rails_helper'

describe '/api/v1/products', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_product
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders product list json' do
      get api_v1_products_url, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('products'))
    end
  end

  context '#show' do
    it 'renders product json' do
      get api_v1_product_url(@product.id), headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('product'))
    end
  end
end
