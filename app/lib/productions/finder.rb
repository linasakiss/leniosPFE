module Productions
  class Finder
    include ActionController::Rendering

    def self.find_product(_current_company, production_params, product_name)
      production = Production.new(production_params)
      return production if product_name.blank?

      product = Product.find_by(name: product_name)
      if product.blank?
        production.errors.add(:product, :blank, message: 'Article introuvable')
        return production
      end
      production.product = product
      production
    end
  end
end
