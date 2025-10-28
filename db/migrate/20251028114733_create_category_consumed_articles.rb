class CreateCategoryConsumedArticles < ActiveRecord::Migration[6.1]
  def change
    create_table :category_consumed_articles do |t|
      t.references :product_category, null: false, foreign_key: true
      t.references :production, null: false, foreign_key: true
      t.float :quantity
      t.string :unit
      t.float :waste_rate
      t.float :loss_rate

      t.timestamps
    end
  end
end
