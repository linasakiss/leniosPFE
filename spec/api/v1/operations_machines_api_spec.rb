require 'rails_helper'

describe '/api/v1/productions', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_product
    seed_bom(product: @product)
    seed_operation(product: @product)
    seed_operation_machines(operation: @operation)
    seed_machines
    seed_production
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders operations machine list json' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      get api_v1_product_operations_machines_url(@product.reference), headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('operations_machines'))
      expect(response).to have_http_status(:ok)
    end
  end

  describe '#show' do
    let(:operation_machine_id) { @operation_machine.id }
    before { get api_v1_product_operations_machine_url(@product.reference, operation_machine_id), headers: { "Authorization": "Basic #{token}" } }

    context 'when operations machine reference exist' do
      it 'returns operations machine json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('operations_machine'))
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when operations machine reference does not exist' do
      let(:operation_machine_id) { 0 }

      it 'returns status code 404' do
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"OprationsMachine-not-found"}')
      end
    end
  end

  context '#create' do
    let!(:operation_machine_1) { OpenStruct.new(id: 2, name: 'Cutting', machine_id: 1, reference: nil, machine_name: @machine.name, machine_ref: @machine.reference, operation_id: 2, product_id: @product.id, batch_size: 1000.0, capacity: 1000.0, batch_duration: 1.0, setup_time: 0.0, recurring_setup_time: false) }

    it 'create operations machine in Json format' do
      post api_v1_product_operations_machines_url(@product.reference), params: {
        operations_machine: {
          "reference": operation_machine_1.reference,
          "batch_size": operation_machine_1.batch_size,
          "batch_duration": operation_machine_1.batch_duration,
          "capacity": operation_machine_1.capacity,
          "recurring_setup_time": operation_machine_1.recurring_setup_time,
          "setup_time": operation_machine_1.setup_time,
          "machine_ref": operation_machine_1.machine_ref
        },
        "operation_name": @operation.name,
        "bom_ref": @bom.reference,
        "step": @operation.step
      }, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_operations_machine'))
      expect(response).to have_http_status(:ok)
    end
  end

  context '#update' do
    let(:operation_machine_id) { @operation_machine.id }

    let!(:operation_machine_2) { OpenStruct.new(id: 2, name: 'Cutting_2', reference: 'REF100', operation_id: 1, product_id: @product.id, batch_size: 300.0, capacity: 300.0, batch_duration: 1.0, setup_time: 0.0, recurring_setup_time: true) }

    it 'update operations machine json' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      @machine2 = Machine.find 2
      patch api_v1_product_operations_machine_url(@product.reference, operation_machine_id), params: {
        operations_machine: {
          "reference": operation_machine_2.reference,
          "machine_ref": @machine2.reference,
          "batch_size": operation_machine_2.batch_size,
          "batch_duration": operation_machine_2.batch_duration,
          "recurring_setup_time": operation_machine_2.recurring_setup_time,
          "setup_time": operation_machine_2.setup_time
        }
      }, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('update_operations_machine'))
      expect(response).to have_http_status(:ok)
    end
  end
end
