class AddPolymorphicAssociationsToStockPickings < ActiveRecord::Migration[6.0]
  def change
    unless column_exists?(:stock_pickings, :origin_location_type)
      add_reference :stock_pickings, :origin_location, polymorphic: true, index: { name: 'index_origin_location' }
    end
    unless column_exists?(:stock_pickings, :destination_location_type)
      add_reference :stock_pickings, :destination_location, polymorphic: true, index: { name: 'index_destination_location' }
    end
    return if column_exists?(:stock_pickings, :origin_document_type)

    add_reference :stock_pickings, :origin_document, polymorphic: true, index: { name: 'index_origin_document' }
  end
end
