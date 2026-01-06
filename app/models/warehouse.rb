class Warehouse < ApplicationRecord
  include WithUUID
  include SpreadsheetArchitect
  include WarehouseBarcodeHelper

  has_many :transactions, dependent: :destroy
  has_many :batches, lambda {
    joins(:transactions)
      .group('batches.id')
      .having(
        'COALESCE(SUM(CASE WHEN transactions.transaction_type = 0 THEN transactions.quantity ELSE 0 END), 0) != ' \
        'COALESCE(SUM(CASE WHEN transactions.transaction_type = 1 THEN transactions.quantity ELSE 0 END), 0)'
      )
      .distinct
  }, through: :transactions
  has_many :delivery_notes, dependent: :destroy
  has_many :warehouses_products, dependent: :destroy
  has_many :inventories, dependent: :destroy
  has_many :products, through: :warehouses_products, dependent: :nullify
  has_many :printers, as: :printed_by, dependent: :nullify # unused
  has_many :automation_products, class_name: 'Product', foreign_key: :default_warehouse_id, dependent: :nullify
  has_many :origin_stock_pickings, as: :origin_location, class_name: 'StockPicking', dependent: :destroy, inverse_of: :origin_location
  has_many :destination_stock_pickings, as: :destination_location, class_name: 'StockPicking', dependent: :destroy, inverse_of: :destination_location
  has_many :destination_locations, as: :documentable, dependent: :destroy, inverse_of: :documentable
  has_many :origin_locations, as: :documentable, dependent: :destroy, inverse_of: :documentable

  belongs_to :printer, optional: true
  belongs_to :parent, class_name: 'Warehouse', optional: true
  has_many :warehouse_areas, -> { undeleted_warehouse }, class_name: 'Warehouse', foreign_key: :parent_id, inverse_of: :parent, dependent: :nullify

  accepts_nested_attributes_for :warehouse_areas, reject_if: :all_blank, allow_destroy: true

  validates :name, presence: true

  scope :undeleted_warehouse, -> { where(deleted: false) }
  scope :deleted_warehouse, -> { where(deleted: true) }
  attribute :available_batch_quantity, default: 0.0

  has_one_attached :qr_code
  has_one_attached :barcode
  after_commit :generate_qr_code_and_bar_code, on: :create

  def update_stock(product_params, current_app)
    validate_payload(product_params)
    errors.empty? ? update_stock_quantity(product_params, current_app) : false
  end

  def update_stock_quantity(product_params, current_app)
    quantity = Warehouse.undeleted_warehouse.where(id: product_params[:warehouse_id]).last.products.find_by(id: product_params[:id]).quantity || 0
    diff_quantity = @new_quantity - quantity
    source_type = product_params.key?(:user_id) ? 'User' : 'App'
    transactorable_id = product_params.key?(:user_id) ? product_params[:user_id] : current_app.id # we need to change the 1 with the app id
    if diff_quantity.positive? # create a transaction in
      Warehouse.undeleted_warehouse.where(id: product_params[:warehouse_id]).last.transactions.create(transactorable_type: source_type, transactorable_id: transactorable_id, product_id: product_params[:id], quantity: diff_quantity, transaction_type: 0, date: Time.zone.now)
    elsif diff_quantity.negative? # create a transaction out
      Warehouse.undeleted_warehouse.where(id: product_params[:warehouse_id]).last.transactions.create(transactorable_type: source_type, transactorable_id: transactorable_id, product_id: product_params[:id], quantity: diff_quantity.abs, transaction_type: 1, date: Time.zone.now)
    end
    true
  end

  def self.without_parent
    Warehouse.left_joins(:warehouse_areas).where(warehouse_areas: { id: nil })
  end

  def validate_payload(product_params)
    return errors.add(:base, 'Product must be present') unless Product.find_by(id: product_params[:id])

    if product_params[:quantity].nil? && product_params[:total_weight].nil?
      errors.add(:base, 'the payload must contain quantity or total_weight')
    elsif product_params.key?(:piece_weight) && product_params.key?(:total_weight)
      @new_quantity = product_params[:total_weight] / product_params[:piece_weight]
    elsif product_params.key?(:quantity)
      @new_quantity = product_params[:quantity]
    elsif !product_params.key?(:piece_weight) || product_params.key?(:total_weight)
      @new_quantity = Product.find_by(id: product_params[:product_id]).weight
      if @new_quantity.nil?
        errors.add(:base, 'total_weight & piece_weight must be present or product weight must be defined')
      end
    end
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ILIKE :search OR description ILIKE :search', search: "%#{params[:search].strip}%")
    end

    if params[:product_id].present?
      warehouse_ids = WarehousesProduct.where(product_id: params[:product_id]).pluck(:warehouse_id)
      result = result.where(id: warehouse_ids)
    end

    if params[:product_category_id].present?
      product_uuids = ProductsCategory.where(product_category_uuid: params[:product_category_id]).pluck(:product_uuid)
      warehouse_ids = WarehousesProduct.joins(:product).where(products: { uuid: product_uuids }).pluck(:warehouse_id)
      result = result.where(id: warehouse_ids)
    end

    result
  end

  def soft_delete
    update(deleted: true)
    update(name: "#{name} (warehouse_deleted) ")
  end

  def products_quantity
    warehouse_areas.map { |w_a| w_a.warehouses_products.map { |wp| wp } }.flatten.group_by(&:product).map { |product, warehouse_products| [product, warehouse_products.sum(&:quantity)] }
  end

  def generate_qr_code_and_bar_code
    GenerateQrWarehouse.new(self, Apartment::Tenant.current).call
    update_column(:code, WarehouseBarcodeHelper.gs1_ean_128_code)
    GenerateBarcodeWarehouse.new(self, Apartment::Tenant.current).call
  end

  def recheck_transactions
    Transaction.joins(:batch, :product)
               .where(warehouse_id: id)
               .distinct
               .select(&:recheck_alert?)
  end
end
