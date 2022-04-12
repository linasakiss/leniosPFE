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
    let(:url) { api_v1_productions_path }

    it 'renders production list json' do
      get api_v1_productions_url, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('productions'))
    end
  end
end
