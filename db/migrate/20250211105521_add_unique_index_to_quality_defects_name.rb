class AddUniqueIndexToQualityDefectsName < ActiveRecord::Migration[6.1]
  def change
    add_index :quality_defects, :name, unique: true
  end
end
