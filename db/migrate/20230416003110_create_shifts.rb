class CreateShifts < ActiveRecord::Migration[6.1]
  def change
    create_table :shifts do |t|
      t.string :name
      t.time :from
      t.time :to

      t.timestamps
    end
  end
end
