module TransactionsHelper
  def transaction_type_icon(transaction_type)
    content = transaction_type == 'out' ? 'indeterminate_check_box' : 'add_box'
    color = transaction_type == 'out' ? 'red-text' : 'green-text'
    content_tag :i, content, class: "material-icons #{color} vertical-mid-align"
  end

  def transactionable_link(transaction)
    if transaction.delivery_note.present?
      return transaction.delivery_note.beautiful_number
    end

    return '-' if transaction.transactionable.blank?

    label = "#{t("activerecord.models.#{transaction.transactionable_type.underscore}")} ##{transaction.transactionable_id}"

    # Special case: InventoryItem with warehouse(indirect link)
    if transaction.transactionable.is_a?(InventoryItem)
      label = transaction.transactionable.inventory.number
      inventory = transaction.transactionable.inventory
      return label if inventory&.warehouse.blank?

      return link_to(
        label,
        warehouse_inventory_path(inventory.warehouse, inventory)
      )
    end

    link_to(label, transaction.transactionable)
  end
end
