class CategoryConsumedArticle < ApplicationRecord
  belongs_to :production
  belongs_to :product_category

  validates :product_category_id, :production_id, presence: true
  validates :quantity, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  after_commit :calculate_waste_and_loss_rate, on: %i[update create]

  def calculate_waste_and_loss_rate
    return unless production.consumed_articles.any?

    loss_rate_formula = Formula.find_by(formula_type: 'CategoryConsumedArticleLossRate')&.formula
    loss_rate = if loss_rate_formula
                  instance_eval(loss_rate_formula)
                else
                  calculate_loss_rate
                end

    waste_rate_formula = Formula.find_by(formula_type: 'CategoryConsumedArticleWasteRate')&.formula
    waste_rate = if waste_rate_formula
                   instance_eval(waste_rate_formula)
                 else
                   calculate_waste_rate
                 end

    update_column(:loss_rate, loss_rate)
    update_column(:waste_rate, waste_rate)
  end

  def calculate_loss_rate
    if production.total_weight.present?
      ((quantity - (production.total_weight * product_category_quantity_proportion)) / quantity) * 100
    else
      ((quantity - total_quantity_from_bom) / total_quantity_from_bom) * 100
    end
  end

  def total_quantity_from_bom
    total_quantity = 0
    production.bom.associations.each do |association|
      total_quantity += production.quantity * association.proportion if association.component.product_categories.include?(product_category)
    end
    total_quantity
  end

  # Calculates the proportion of the product category in the total quantity of the BOM
  def product_category_quantity_proportion
    total_quantity = 0
    production.bom.associations.each do |association|
      total_quantity += association.proportion if association.component.product_categories.include?(product_category)
    end
    total_quantity / production.bom.associations.where(unit: Production::WEIGHT_UNITS).sum(:proportion)
  end

  def calculate_waste_rate
    total_waste = production.wastes.joins(product: :product_categories).where(product_categories: { id: product_category_id }).sum(:quantity)
    (total_waste / quantity) * 100
  end
end
