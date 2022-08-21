class AddTransactorableToTransactions < ActiveRecord::Migration[5.2]
  def up
    add_reference :transactions, :transactorable, polymorphic: true, index: true
    migrate_old_user_data
  end

  def down
    remove_reference
  end

  private

  def migrate_old_user_data
    Transaction.where.not(user_id: nil).each do |transaction|
      transaction.update_columns(transactorable_type: 'User', transactorable_id: transaction.user_id)
    end
  end

  def remove_reference
    remove_column :transactions, :transactorable_type
    remove_column :transactions, :transactorable_id
  end
end
