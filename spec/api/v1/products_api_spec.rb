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
      get api_v1_product_url(@product.reference), headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('product'))
    end
  end

  context '#create' do
    let!(:product_2) { OpenStruct.new(id: 2, name: 'test', quantity: 0.0, is_component: false, is_final_product: true, uuid: '0527b94a-337e-4c78-801f-8ba7e6589931', tag_name: nil, reference: '', code: '', weight: nil, is_semi_finished: false, product_category_id: nil) }
    it 'create product json' do
      post api_v1_products_url, params: {
        product: {
          "id": product_2.id,
          "name": product_2.name,
          "quantity": product_2.quantity,
          "is_component": product_2.is_component,
          "is_final_product": product_2.is_final_product,
          "uuid": product_2.uuid,
          "tag_name": product_2.tag_name,
          "reference": product_2.reference,
          "code": product_2.code,
          "weight": product_2.weight,
          "is_semi_finished": product_2.is_semi_finished,
          "product_category_id": product_2.product_category_id
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_product'))
    end
  end
  context '#update' do
    let!(:product_2) { OpenStruct.new(id: 1, name: 'test', quantity: 0.0, is_component: false, is_final_product: true, uuid: '0527b94a-337e-4c78-801f-8ba7e6589931', tag_name: nil, reference: '', code: '', weight: nil, is_semi_finished: false, product_category_id: nil) }
    it 'update product json' do
      patch api_v1_product_url(@product.reference), params: {
        product: {
          "name": product_2.name,
          "quantity": product_2.quantity,
          "is_component": product_2.is_component,
          "is_final_product": product_2.is_final_product,
          "uuid": product_2.uuid,
          "tag_name": product_2.tag_name,
          "reference": product_2.reference,
          "code": product_2.code,
          "weight": product_2.weight,
          "is_semi_finished": product_2.is_semi_finished,
          "product_category_id": product_2.product_category_id
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_product'))
    end
  end
end
