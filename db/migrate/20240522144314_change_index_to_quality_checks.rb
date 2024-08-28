class ChangeIndexToQualityChecks < ActiveRecord::Migration[6.1]
  def up
    remove_reference :quality_checks, :workorder, null: false, foreign_key: true
    remove_reference :quality_checks, :operation, null: false, foreign_key: true
    remove_reference :quality_checks, :machine, null: false, foreign_key: true

    add_reference :quality_checks, :operation, foreign_key: true
    add_reference :quality_checks, :machine, foreign_key: true
  end

  def down
    add_reference :quality_checks, :workorder, foreign_key: true
    add_reference :quality_checks, :operation, foreign_key: true
    add_reference :quality_checks, :machine, foreign_key: true

    remove_reference :quality_checks, :operation, foreign_key: true
    remove_reference :quality_checks, :machine, foreign_key: true
  end
end
