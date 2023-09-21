require 'rails_helper'
describe '/api/v1/operators', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_function
    seed_operator
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  describe '#index' do
    it 'returns all operators' do
      get api_v1_operators_url, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('operators'))
      expect(response).to have_http_status(:ok)
    end
  end

  describe '#show' do
    it 'renders operator json' do
      get api_v1_operator_url(@operator.id), headers: { "Authorization": "Basic #{token}" }
    end

    context '#when operator.id does not exist' do
      let(:operator_id) { 0 }

      it 'returns status code 404' do
        get api_v1_operator_url(operator_id), headers: { "Authorization": "Basic #{token}" }
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"operator-not-found"}')
      end
    end
  end

  describe '#create' do
    let!(:operator) { OpenStruct.new(id: 2, full_name: 'operator 2', number: '8461') }

    it 'creates operator in Json format' do
      post api_v1_operators_url, params: {
        operator: {
          "full_name": operator.full_name,
          "number": operator.number
        },
        "function_ref": @function.reference
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_operator'))
      expect(response).to have_http_status(:success)
    end
  end

  context '#update' do
    let!(:operator) { OpenStruct.new(id: 1, full_name: 'operator', number: '2541') }
    it 'update operator json' do
      put api_v1_operator_url(@operator.id), params: {
        operator: {
          "full_name": operator.full_name,
          "number": operator.number
        },
        "function_ref": @function.reference
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_operator'))
      expect(response).to have_http_status(:success)
    end
  end
end
