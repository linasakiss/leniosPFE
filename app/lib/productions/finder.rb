module Productions
  class Finder
    include ActionController::Rendering

    def self.find_product(current_company, production_params, product_name)
      production = current_company.productions.new(production_params)
      return production if product_name.blank?
      product = current_company.products.find_by(name: product_name)
      if product.blank?
        production.errors.add(:product, :blank, message: 'Article introuvable')
        return production
      end
      production.product = product
      production
    end
  end
end
