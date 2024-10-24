class AddStockPickingViewFeatureToCompanies < ActiveRecord::Migration[6.1]
  def up
    Company.find_each do |company|
      features = company.features || {}
      features['stock_picking_view_feature'] = false
      company.update_column(:features, features)
    end
  end

  def down
    Company.find_each do |company|
      features = company.features || {}
      features.delete('stock_picking_view_feature')
      company.update_column(:features, features)
    end
  end
end
