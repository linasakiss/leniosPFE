module Productions
  class Finder
    def self.find_product(current_company, production_params, product_name)
      production = current_company.productions.new(production_params)
      if product_name.present?
        product = current_company.products.find_by(name: product_name)
        production.errors.add(:product, :blank, message: 'Article introuvable')
        return render :new, alert: "L'article choisit n'a pas été trouvé. Veuillez tout d'abbord l'ajouter au système" if product.blank?
        production.product = product
        return production
      end
    end
  end
end
