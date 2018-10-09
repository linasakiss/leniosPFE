class CreateCompanyTypes < ActiveRecord::Migration[5.2]
  def change
    create_table :company_types do |t|
      t.string :name
      t.boolean :ordering, default: false
      t.boolean :manufacturing, default: false
      t.boolean :expenses, default: false
      t.boolean :stock, default: true

      t.timestamps
    end
  end
end
