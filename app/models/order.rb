class Order < ApplicationRecord
  include WithUUID
  include RailsSortable::Model
  set_sortable :sort

  belongs_to :company, optional: true
  belongs_to :customer, optional: true
  has_many :productions, dependent: :nullify
  has_many :transactions, dependent: :nullify
  has_many :workorders, dependent: :destroy
  has_many :workorder_productions, through: :workorders, source: :productions

  validates :note, presence: true, if: -> { customer.blank? }

  accepts_nested_attributes_for :workorders, reject_if: :all_blank, allow_destroy: true

  validates :customer, presence: true, if: -> { !internal }
  validates :duedate, presence: true

  after_create :assign_number_and_status

  enum step: %w[pending production stocked delivered archived]

  scope :internal, -> { where(internal: true) }
  scope :external, -> { where(internal: false) }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:step].present?
      result = result.where(step: params[:step])
    end
    if params[:customer].present?
      result = result.where(customer_id: params[:customer])
    end
    if params[:search].present?
      result = result.joins(:customer).where('customers.name ILIKE :search OR orders.note ILIKE :search OR CAST (number AS VARCHAR) ILIKE :search', search: "%#{params[:search].strip}%")
    end
    result
  end

  def clean_workorders
    @clean_workorders = workorders.external.group(:product).sum(:quantity)
  end

  def produced_quantity_for_product(product)
    workorder_productions.where(product: product).sum(:quantity)
  end

  def beautiful_number
    number.to_s.rjust(4, '0')
  end

  def customized_number
    prefix = customer&.name || note
    prefix.truncate(16) + ' - ' + beautiful_number
  end

  def assign_number_and_status
    return if rake_command?

    number = if Order.last(2).first.number.nil?
               1
             else
               Order.last(2).first.number + 1
             end
    update(number: number, color: choose_color(number))
    pending!
  end

  def choose_color(number)
    generator = ColorGenerator.new saturation: 0.73, lightness: 0.68

    (number % 16).times do
      generator.create_hex
    end

    generator.create_hex
  end

  def partially_delivered?
    return true if transactions.includes(:product).where(transaction_type: 'out', products: { is_final_product: true }).any?

    false
  end

  def partially_produced?
    return true if productions.any?

    return true if Production.where(workorder: workorders.external).any?

    false
  end

  def rake_command?
    ENV['_']&.include? 'rake'
  end
end
