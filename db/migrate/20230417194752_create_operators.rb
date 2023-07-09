class CreateOperators < ActiveRecord::Migration[6.1]
  def change
    create_table :functions do |t|
      t.string :name

      t.timestamps
    end

    create_table :operators do |t|
      t.string :full_name
      t.string :number
      t.references :function, foreign_key: true

      t.timestamps
    end
  end
end
