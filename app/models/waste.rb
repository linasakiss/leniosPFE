class Waste < ApplicationRecord
  belongs_to :product
  belongs_to :production
  has_one :machine, through: :production

  validates :unit, inclusion: { in: DEFAULT_UNITS }
  validates :reference, uniqueness: { allow_blank: true }

  after_initialize :init

  attribute :wastable, default: false
  attribute :scrapable, default: false
  attribute :reusable, default: false

  after_commit :on_update_integrations_callbacks, on: [:update]
  after_commit :on_create_integrations_callbacks, on: [:create]

  enum waste_type: { common: 0, non_conformity: 1, global: 2, reusable: 3 }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.joins(:production).where('productions.date >= ?', params[:since]) if params[:since]

    result = result.joins(:production).where('productions.date <= ?', params[:till]) if params[:till]

    result = result.joins(:production).where('productions.user_id = ?', params[:user_id]) if params[:user_id]

    result = result.joins(:production).where('productions.machine_id = ?', params[:machine_id]) if params[:machine_id]

    result
  end

  def calculate_cost
    production.warehouse_transactions.where(product: product).sum { |t| t.batch&.unit_price.to_f * quantity.to_f }.nonzero? || product.buy_price.to_f * quantity.to_f
  end

  def on_create_integrations_callbacks
    return unless Make.active.any? || Serverless.active.exists? || Odoo.active.exists?

    Integration.on_create_callbacks(self)
  end

  def on_update_integrations_callbacks
    return unless Make.active.any? || Serverless.active.exists? || Odoo.active.exists?

    Integration.on_update_callbacks(self)
  end

  def init
    self.unit ||= 'kg'
  end
end
