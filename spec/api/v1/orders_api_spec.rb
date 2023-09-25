require 'rails_helper'

describe '/api/v1/orders', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_customer
    seed_order(@customer)
    seed_product
    seed_custom_properties('Order')

    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders order list json' do
      get api_v1_orders_url, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('orders'))
    end
  end

  describe '#show' do
    let!(:order_uuid) { @order.uuid }

    context '#when order_uuid does not exist' do
      let!(:order_uuid) { 0 }

      it 'returns status code 404' do
        get api_v1_order_url(order_uuid), headers: { "Authorization": "Basic #{token}" }
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"order-not-found"}')
      end
    end

    context '#when order_uuid is provided' do
      it 'renders order json' do
        get api_v1_order_url(@order.uuid), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('order'))
      end
    end

    context '#when order_number is provided' do
      it 'renders order json' do
        get api_v1_order_url(@order.number), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('order'))
      end
    end

    context '#when reference is provided' do
      it 'renders order json' do
        get api_v1_order_url(@order.reference), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('order'))
      end
    end
  end

  context '#create' do
    let!(:demand_line_items) { OpenStruct.new(product_id: @product.id, quantity: 0.2) }
    let!(:order_3) { OpenStruct.new(number: 599732387, uuid: '05c92e2c-e4f6-419f-a064-aabcb14d08aa', reference: nil, duedate: DateTime.current.beginning_of_day, customer_id: @customer.id, customer_name: @customer.name, step: 'pending', note: 'test_create', custom_properties: { @custom_property.label.to_s => 'Germany 2' }) }
    it 'create order json' do
      post api_v1_orders_url, params:
        {
          "number": order_3.number,
          "uuid": order_3.uuid,
          "reference": order_3.reference,
          "duedate": order_3.duedate,
          "customer_id": order_3.customer_id,
          "customer_name": order_3.customer_name,
          "step": order_3.step,
          "note": order_3.note,
          "#{@custom_property.label}": 'Germany 2',
          "demand_line_items": [
            {
              "product_id": demand_line_items.product_id,
              "quantity": demand_line_items.quantity
            }
          ]
        }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_order'))
    end
  end

  context '#update by reference' do
    let!(:demand_line_items) { OpenStruct.new(product_id: @product.id, quantity: 0.2) }
    let!(:order_3) { OpenStruct.new(number: 599732387, uuid: '05c92e2c-e4f6-419f-a064-aabcb14d08aa', reference: @order.reference, duedate: DateTime.current.beginning_of_day, customer_id: @customer.id, customer_name: @customer.name, step: 'pending', note: 'test_create', custom_properties: { @custom_property.label.to_s => 'Spain' }) }
    it 'update order json' do
      patch api_v1_order_url(@order.reference), params: {
        "number": order_3.number,
        "uuid": order_3.uuid,
        "reference": order_3.reference,
        "duedate": order_3.duedate,
        "customer_id": order_3.customer_id,
        "step": order_3.step,
        "note": order_3.note,
        @custom_property.label.to_s => 'Spain',
        "demand_line_items": [
          {
            "product_id": demand_line_items.product_id,
            "quantity": demand_line_items.quantity
          }
        ]
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('update_order'))
    end
  end

  context '#update by uuid' do
    let!(:demand_line_items) { OpenStruct.new(product_id: @product.id, quantity: 0.2) }
    let!(:order_3) { OpenStruct.new(number: 45893, uuid: '05c92e2c-e4f6-419f-a064-aabcb14d08aa', reference: 'rerf 1', duedate: DateTime.current.beginning_of_day, customer_id: @customer.id, customer_name: @customer.name, step: 'pending', note: 'test_create', custom_properties: { @custom_property.label.to_s => 'Spain' }) }
    it 'update order json' do
      patch api_v1_order_url(@order.uuid), params: {
        "number": order_3.number,
        "uuid": order_3.uuid,
        "reference": order_3.reference,
        "duedate": order_3.duedate,
        "customer_id": order_3.customer_id,
        "step": order_3.step,
        "note": order_3.note,
        @custom_property.label.to_s => 'Spain',
        "demand_line_items": [
          {
            "product_id": demand_line_items.product_id,
            "quantity": demand_line_items.quantity
          }
        ]
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('update_order'))
    end
  end
end
