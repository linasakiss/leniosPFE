require 'rails_helper'

describe '/api/v1/boms', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_app
    seed_product
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  describe '#create' do
    let!(:bom1) { OpenStruct.new(id: 1, name: 'milk', sequence: nil, reference: 'm1', proportion: 0.6, unit: 'L', required_quantity: '{"m1":0.6,"e1":5.0,"f1":0.8}', code: 'milk 1.0.2.0', flat: false, wastable: true, global_waste_consumable: false, non_conformity_consumable: false, scrapable: false, variable_consumption: false) }
    let!(:bom2) { OpenStruct.new(id: 2, name: 'egg', sequence: nil, reference: 'e1', proportion: 5.0, unit: 'pcs', required_quantity: '{"m1":0.6,"e1":5.0,"f1":0.8}', code: 'egg 1.89.0', flat: false, wastable: true, global_waste_consumable: false, non_conformity_consumable: false, scrapable: false, variable_consumption: false) }
    let!(:bom3) { OpenStruct.new(id: 3, name: 'flour', sequence: nil, reference: 'f1', proportion: 0.8, unit: 'KG', required_quantity: '{"m1":0.6,"e1":5.0,"f1":0.8}', code: 'flour 0.1.0', flat: false, wastable: true, global_waste_consumable: false, non_conformity_consumable: false, scrapable: false, variable_consumption: false) }

    it 'Creates a BoM' do
      bom_params = {
        "bom_name": 'BoM 1',
        "bom_ref": 'RBM1',
        "associations":

        [
          {
            "name": bom1.name,
            "code": bom1.code,
            "reference": bom1.reference,
            "unit": bom1.unit,
            "proportion": bom1.proportion,
            "flat": bom1.flat,
            "global_waste_consumable": bom1.global_waste_consumable,
            "non_conformity_consumable": bom1.non_conformity_consumable,
            "scrapable": bom1.scrapable,
            "variable_consumption": bom1.variable_consumption,
            "wastable": bom1.wastable,
            "sequence": bom1.sequence
          },
          {
            "name": bom2.name,
            "code": bom2.code,
            "reference": bom2.reference,
            "unit": bom2.unit,
            "proportion": bom2.proportion,
            "flat": bom2.flat,
            "global_waste_consumable": bom2.global_waste_consumable,
            "non_conformity_consumable": bom2.non_conformity_consumable,
            "scrapable": bom2.scrapable,
            "variable_consumption": bom2.variable_consumption,
            "wastable": bom2.wastable,
            "sequence": bom2.sequence
          },
          {
            "name": bom3.name,
            "code": bom3.code,
            "reference": bom3.reference,
            "unit": bom3.unit,
            "proportion": bom3.proportion,
            "flat": bom3.flat,
            "global_waste_consumable": bom3.global_waste_consumable,
            "non_conformity_consumable": bom3.non_conformity_consumable,
            "scrapable": bom3.scrapable,
            "variable_consumption": bom3.variable_consumption,
            "wastable": bom3.wastable,
            "sequence": bom3.sequence
          }
        ]
      }

      post api_v1_product_boms_url(product_reference: @product.reference, product_id: @product.id), params: {
        tag_name: 'chocolat cake',
        code: 'chocolat 8.0',
        weight: 500,
        bom: bom_params
      }, headers: { "Authorization": "Basic #{token}" }

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_bom'))
    end
  end

  context '#update' do
    let!(:bom1) { OpenStruct.new(id: 1, name: 'milk', reference: 'm1', proportion: 0.6, unit: 'L', code: 'milk 1.0.2.0') }

    it 'Updates a BoM' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      @component = create(:raw_material)
      @association = seed_association(component_id: @component.id, final_product_id: @product.id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')

      patch api_v1_product_bom_url(@product.reference, @component.reference), params: { "proportion": 0.8 }, headers: { "Authorization": "Basic #{token}" }
      @required_quantity = @association.final_product.all_required_qty_component_references_recursion(@association.bom, 1).to_json
      expect(JSON.parse(response.body)).to eq(api_json_fixture('update_bom'))
      expect(response).to have_http_status(:ok)
    end
  end

  context '#show' do
    it 'Renders BOM json' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      @component = create(:raw_material)
      @association = seed_association(component_id: @component.id, final_product_id: @product.id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')
      get api_v1_product_bom_url(@product.id, @component.reference), headers: { "Authorization": "Basic #{token}" }
      @required_quantity = @product.all_required_qty_component_references_recursion(@association.bom, 1).to_json
      expect(JSON.parse(response.body)).to eq(api_json_fixture('bom'))
      expect(response).to have_http_status(:ok)
    end
  end

  context '#index' do
    it 'Renders BOMS list json' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      @component = create(:raw_material)
      @association = seed_association(component_id: @component.id, final_product_id: @product.id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')
      get api_v1_product_boms_url(@product.id), headers: { "Authorization": "Basic #{token}" }
      @required_quantity = @product.all_required_qty_component_references_recursion(@association.bom, 1).to_json
      expect(JSON.parse(response.body)).to eq(api_json_fixture('boms'))
      expect(response).to have_http_status(:ok)
    end
  end
end
