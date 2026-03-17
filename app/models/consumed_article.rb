class ConsumedArticle < ApplicationRecord
  belongs_to :production
  belongs_to :product

  has_many :consumed_article_batches, dependent: :destroy
  has_many :batches, through: :consumed_article_batches

  validates :product_id, uniqueness: { scope: :production_id }
  # validates :quantity, presence: true # it is disabled for to assurate the logic of the unknown association proportion (variable_consumption) but is it still validates at the bottom

  after_save :calculate_quantity

  after_commit :create_transactions, :on_create_integrations_callbacks, on: :create
  after_commit :update_transactions, :on_update_integrations_callbacks, on: :update
  before_destroy :check_product_before_destroy_production, :on_destroy_integrations_callbacks

  def calculate_quantity
    quantity_formula = Formula.find_by(formula_type: 'ConsumedArticleQuantity')&.formula
    new_quantity = quantity_formula.present? ? instance_eval(quantity_formula) : quantity
    update_column(:quantity, new_quantity) if new_quantity
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.joins(:production).where('productions.date >= ?', params[:since]) if params[:since]

    result = result.joins(:production).where('productions.date <= ?', params[:till]) if params[:till]

    result = result.joins(:production).where('productions.user_id = ?', params[:user_id].to_i) if params[:user_id]

    result = result.joins(:production).where('productions.machine_id = ?', params[:machine_id].to_i) if params[:machine_id]

    result
  end

  def check_product_before_destroy_production
    production.consumed_articles.each do |consumed_article|
      if production.workorder&.consumed_article_id&.include? consumed_article.product_id
        if production.workorder.productions.count > 1
          production.workorder.productions.last.consumed_articles.new(production_id: consumed_article.production_id, quantity: consumed_article.quantity, cost: consumed_article.cost, scrap_rate: consumed_article.scrap_rate, unit: consumed_article.unit, product_id: consumed_article.product_id).save
        else
          production.workorder.update(consumed_article_id: production.workorder.consumed_article_id - [consumed_article.product_id])
        end
      end
    end
  end

  def on_update_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_update_callbacks(self)
  end

  def on_create_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_create_callbacks(self)
  end

  def on_destroy_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_destroy_callbacks(self)
  end

  def create_transactions
    allocated_products = production.workorder&.allocated_products&.for_product(product.id)
    return unless production.current_company.production_auto_sync_raw_material_stock || allocated_products&.any?

    transactions = production.workorder.stock_pickings.find_by(product: product)&.transactions&.order(:created_at)

    if transactions&.any?
      transactions.each do |transaction|
        batch = transaction.batch
        consumed_quantity = consumed_article_batches.sum(:quantity) || 0

        break if consumed_quantity >= quantity

        required_quantity = quantity - consumed_quantity

        batch_available_quantity = transaction.quantity - batch.consumed_article_batches.where(consumed_article_id: production.workorder.productions.flat_map(&:consumed_article_ids)).sum(:quantity)
        next if batch_available_quantity.negative?

        transaction_quantity = required_quantity > batch_available_quantity ? batch_available_quantity : required_quantity

        consumed_article_batches.create!(batch: batch, quantity: transaction_quantity)
      end
    else
      transaction_quantity_created = 0

      # Create transactions for allocated products

      allocated_products&.order(id: :asc)&.each do |allocated_product|
        break if transaction_quantity_created >= quantity.to_f

        transaction_quantity = quantity > allocated_product.quantity ? allocated_product.quantity : quantity

        allocated_product.batch.available_on_warehouses.each do |warehouse| # Find avialable Batches on warehouses
          break if transaction_quantity_created >= quantity.to_f

          transaction_quantity = transaction_quantity > warehouse.available_batch_quantity ? warehouse.available_batch_quantity : transaction_quantity
          Transaction.create(batch_id: allocated_product.batch.id, transaction_type: :out, product: product, quantity: transaction_quantity, warehouse_id: warehouse.id, transactionable_type: 'Production', transactionable_id: production_id, user_id: production.user.id, date: production.date || Time.zone.now, transactorable_type: 'User', transactorable_id: production.user.id)
          transaction_quantity_created += transaction_quantity
        end

        transaction_quantity >= allocated_product.quantity ? allocated_product.destroy : allocated_product.update(quantity: allocated_product.quantity - transaction_quantity)
      end

      return unless production.current_company.production_auto_sync_raw_material_stock

      transaction_quantity = quantity.to_f - transaction_quantity_created
      return if transaction_quantity.zero?

      target_warehouse_id = product.default_warehouse_id || production.current_company.production_auto_sync_raw_material_default_warehouse_id
      Transaction.create(transaction_type: :out, product: product, quantity: transaction_quantity, warehouse_id: target_warehouse_id, transactionable_type: 'Production', transactionable_id: production_id, user_id: production.user.id, date: production.date || Time.zone.now, transactorable_type: 'User', transactorable_id: production.user.id)
    end
  end

  def costs
    production.warehouse_transactions.where(product: product).sum { |transaction| (transaction.batch&.unit_price.to_f * transaction.quantity) }
  end

  def update_transactions
    affected_transactions = production.warehouse_transactions.where(product: product).where.not(batch_id: nil).order(id: :asc)
    affected_transactions.each do |transaction|
      transaction.destroy
      allocated_product = production.workorder.allocated_products.find_or_initialize_by(product: transaction.product, batch: transaction.batch)
      allocated_product.quantity = allocated_product.quantity + transaction.quantity
      allocated_product.save!
    end

    production.warehouse_transactions.where(product: product).find_each(&:destroy)
    create_transactions
  end

  def scrap_rate
    return unless super

    (super * 100).round(2)
  end

  def loss_rate
    return unless super

    (super * 100).round(2)
  end

  def batches
    hash = {}
    production.warehouse_transactions.where(product: product).find_each do |transaction|
      hash[transaction.batch.id] = transaction.quantity if transaction.batch
    end
    hash
  end

  def self.recussion_batch(batch_id)
    batch_origin = []

    batch = Batch.find(batch_id)
    # hash = {batch_id => batch.transactions.inbound.where(product: batch.product).sum(:quantity)}

    batch.transactions.inbound.each do |transaction|
      next unless transaction.transactionable
      next if transaction.transactionable_type == 'InventoryItem'

      transaction.transactionable.consumed_articles.map(&:batches).each do |btch|
        btch.each do |btch_id, qty|
          batch_origin << { btch_id => qty }
          batch_origin.concat(recussion_batch(btch_id))
        end
      end
      # else
      # Collect hash3 values
      # hash3 << {transaction.batch.id => transaction.batch.transactions.inbound.where(product: batch.product).sum(:quantity)}
    end

    [batch_origin]
  end

  def all_consumption_recursion
    production.warehouse_transactions.where(product: product).map do |transaction|
      hash = { transaction.batch => transaction.quantity }
      transaction.batch&.transactions&.productions&.each do |trans|
        trans.transactionable.consumed_articles.each do |conso|
          conso.all_consumption_recursion << hash
        end
      end
    end
  end
end
