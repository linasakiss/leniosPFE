class ConsumedArticle < ApplicationRecord
  belongs_to :production
  belongs_to :product

  validates :product_id, uniqueness: { scope: :production_id } # rubocop:disable Rails/UniqueValidationWithoutIndex

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.joins(:production).where('productions.date >= ?', params[:since]) if params[:since]

    result = result.joins(:production).where('productions.date <= ?', params[:till]) if params[:till]

    result = result.joins(:production).where('productions.user_id = ?', params[:user_id].to_i) if params[:user_id]

    result = result.joins(:production).where('productions.machine_id = ?', params[:machine_id].to_i) if params[:machine_id]

    result
  end

  def scrap_rate
    return unless super

    (super * 100).round(2)
  end
end
