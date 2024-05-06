class AddQualityAttToProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :products, :quality_att, :jsonb, default: {}
  end
end
