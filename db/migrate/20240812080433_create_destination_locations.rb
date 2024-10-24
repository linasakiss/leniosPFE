class CreateDestinationLocations < ActiveRecord::Migration[6.1]
  def change
    create_table :destination_locations do |t|
      t.references :documentable, polymorphic: true, null: false

      t.timestamps
    end
  end
end
