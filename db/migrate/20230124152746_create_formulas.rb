class CreateFormulas < ActiveRecord::Migration[6.1]
  def change
    create_table :formulas do |t|
      t.string :formula
      t.string :formula_type

      t.timestamps
    end
  end
end
