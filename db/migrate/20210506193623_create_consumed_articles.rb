class CreateConsumedArticles < ActiveRecord::Migration[5.2]
  def up
    create_table :consumed_articles do |t|
      t.references :production, foreign_key: true
      t.float :quantity
      t.float :cost
      t.float :scrap_rate
      t.string :unit
      t.references :product, foreign_key: true

      t.timestamps
    end
    calculate_old_productions_consumed_articles
  end

  def down
    drop_table :consumed_articles
  end

  private

  def calculate_old_productions_consumed_articles
    Production.all.each(&:calculate_and_save_consumed_articles)
  end
end
