class Order < ApplicationRecord
  belongs_to :company
  belongs_to :customer
  has_many :productions, dependent: :nullify
  has_many :transactions, dependent: :nullify
  has_many :workorders, dependent: :destroy

  accepts_nested_attributes_for :workorders, reject_if: :all_blank, allow_destroy: true

  validates :customer, presence: true
  validates :duedate, presence: true


  after_create :assign_number_and_status

  enum step: %w[pending production stocked delivered archived]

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
    result = workorders.uniq { |workorder| workorder[:product_id] }
    result.each_with_index do |workorder, i|
      result[i][:quantity] = workorders.where(product: workorder.product).sum(:quantity)
    end
    result
  end

  def beautiful_number
    number.to_s.rjust(4, '0')
  end

  def customized_number
    customer.name.truncate(16) + ' - ' + beautiful_number
  end

  def assign_number_and_status
    number = if company.orders.last(2).first.number.nil?
               1
             else
               company.orders.last(2).first.number + 1
             end
    update(number: number, color: choose_color(number))
    pending!
  end

  def choose_color(number)
    generator = ColorGenerator.new saturation: 0.73, lightness: 0.68
    (number % 10).times do
      generator.create_hex
    end
    generator.create_hex
  end

  def partially_delivered?
    return true if transactions.includes(:product).where(transaction_type: 'out', products: { is_final_product: true } ).any?
    false
  end

  def partially_producted?
    return true if productions.count != 0
    false
  end
end
