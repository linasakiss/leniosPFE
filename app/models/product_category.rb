class ProductCategory < ApplicationRecord
  include RailsSortable::Model

  validates :name, presence: true
  validates :name, uniqueness: { message: 'La Catégorie existe deja' }

  has_many :products_categories, foreign_key: :product_category_uuid, primary_key: :uuid, inverse_of: :product_category, dependent: :destroy
  has_many :products, through: :products_categories, primary_key: :uuid
  set_sortable :sort, without_updating_timestamps: true
  has_many :goals, as: :goalable, dependent: :destroy, inverse_of: :goalable
  has_one_attached :picture

  accepts_nested_attributes_for :products, allow_destroy: true

  after_initialize :set_uuid, if: :new_record?

  after_commit :add_color, on: :create

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end

  def add_color
    return if color.present?

    update_column(:color, choose_color(id))
  end

  def choose_color(number)
    generator = ColorGenerator.new saturation: 0.73, lightness: 0.68

    (number % 16).times do
      generator.create_hex
    end

    generator.create_hex
  end

  def set_uuid
    self.uuid ||= SecureRandom.uuid
  end
end
