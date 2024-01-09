require 'rails_helper'

describe '/api/v1/consumedarticles', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_product
    seed_machines
    seed_user
    seed_production
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_consumed_article
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders consumed_articles list json' do
      get api_v1_consumed_articles_url, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('consumed_articles'))
    end
  end

  describe '#show' do
    before { get api_v1_consumed_articles_url(consumed_articles), headers: { "Authorization": "Basic #{token}" } }
    let(:consumed_articles) { @consumed_article.id }

    context '#when consumed_article exist' do
      it 'renders consumed_article json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('consumed_article'))
      end
    end
  end

  context 'create' do
    let!(:consumed_article) { OpenStruct.new(id: 2, quantity: 4602.0, unit: 'kg', scrap_rate: 0, reference: 'RF612379') }

    it 'creates consumed_article in JSON format' do
      post api_v1_consumed_articles_url, params: {
        consumed_article: {
          "production_id": @production.id,
          "product_name": consumed_article.product_name,
          "product_ref": @product.reference,
          "quantity": consumed_article.quantity,
          "unit": consumed_article.unit,
          "scrap_rate": consumed_article.scrap_rate,
          "reference": consumed_article.reference
        }
      }, headers: { 'Authorization' => "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_consumed_article'))
    end
  end

  context 'update' do
    let!(:consumed_article) { OpenStruct.new(id: 1, quantity: 4602.0, unit: 'kg', scrap_rate: 0.0, reference: 'RF612379') }
    it 'creates consumed_article in JSON format' do
      put api_v1_consumed_article_url(@consumed_article.id), params: {
        consumed_article: {
          "production_id": @production.id,
          "product_name": consumed_article.product_name,
          "product_ref": @product.reference,
          "quantity": consumed_article.quantity,
          "unit": consumed_article.unit,
          "scrap_rate": consumed_article.scrap_rate,
          "reference": consumed_article.reference
        }
      }, headers: { 'Authorization' => "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('update_consumed_article'))
    end
  end
end
