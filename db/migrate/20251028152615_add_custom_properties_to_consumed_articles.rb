class AddCustomPropertiesToConsumedArticles < ActiveRecord::Migration[6.1]
  def change
    add_column :consumed_articles, :custom_properties, :jsonb, null: false, default: {}, index: { using: :gin }
  end
end
