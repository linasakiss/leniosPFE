class AddOperationIdAndUpdateValueTypeToQualityCheck < ActiveRecord::Migration[6.1]
  def up
    add_reference :quality_checks, :operation, foreign_key: true

    change_column :quality_checks, :value, :float, using: 'value::float'
  end

  def down
    remove_reference :quality_checks, :operation, foreign_key: true

    change_column :quality_checks, :value, :string, using: 'value::text'
  end
end
