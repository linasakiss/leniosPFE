class AddUniquenessIndexToConsumedArticles < ActiveRecord::Migration[6.1]
  def change
    add_index :consumed_articles, %i[product_id production_id], unique: true
  end
end
