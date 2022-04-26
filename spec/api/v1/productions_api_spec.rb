require 'rails_helper'

describe '/api/v1/productions', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_production
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders production list json' do
      get api_v1_productions_url, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('productions'))
    end
  end

  describe '#show' do
    before { get api_v1_production_url(production_id), headers: { "Authorization": "Basic #{token}" } }
    let(:production_id) { @production.id }

    context '#when production_id does not exist' do
      let(:production_id) { 0 }

      it 'returns status code 404' do
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"production-not-found"}')
      end
    end

    context '#when production_id exist' do
      it 'renders production json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('production'))
      end
    end
  end
end
