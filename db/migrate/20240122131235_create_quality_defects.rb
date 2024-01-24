class CreateQualityDefects < ActiveRecord::Migration[6.1]
  def change
    create_table :quality_defects do |t|
      t.string :name
      t.string :quality_defect_type
      t.string :color

      t.timestamps
    end
  end
end
