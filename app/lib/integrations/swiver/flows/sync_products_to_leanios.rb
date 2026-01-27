module Integrations
  module Swiver
    module Flows
      class SyncProductsToLeanios < Base
        def send_to_leanios(swiver_products)
          swiver_products.each do |sw|
            product_data = {
              id: sw.id,
              name: sw.name,
              reference: sw.reference,
              manufacturer_ref: sw.manufacturer_ref,
              internal_ref: sw.internal_ref,
              unit: sw.unit&.dig('code'),
              unit_price: sw.unit_price
            }

            product, is_new = find_or_create_product(product_data)

            if is_new && sw.unit_price.present?
              create_sell_price(product, sw.unit_price)
            end
          end
        end

        private

        def float_equal?(num_a, num_b, epsilon = 0.0001)
          return false if num_a.nil? || num_b.nil?

          (num_a.to_f - num_b.to_f).abs < epsilon
        end

        def find_or_create_product(product_data)
          manufacturer_ref = product_data[:manufacturer_ref].presence
          internal_ref     = product_data[:internal_ref].presence
          swiver_ref       = product_data[:reference].presence
          swiver_id        = product_data[:id]

          prioritized_reference = manufacturer_ref || internal_ref || swiver_ref

          leanios_product = ::Product.find_by(reference: prioritized_reference) ||
                            ::Product.find_by(foreign_id: swiver_id)

          if leanios_product
            updates = {}
            updates[:reference]  = prioritized_reference if leanios_product.reference.blank? || leanios_product.reference != prioritized_reference
            updates[:foreign_id] = swiver_id if leanios_product.foreign_id.blank? || leanios_product.foreign_id != swiver_id

            if manufacturer_ref.present? && internal_ref.present? && (leanios_product.customer_reference.blank? || leanios_product.customer_reference != internal_ref)
              updates[:customer_reference] = internal_ref
            end

            PaperTrail.request(whodunnit: 'swiver integration (sync product)') do
              leanios_product.update!(updates) if updates.any?
            end
            Rails.logger.info "Product already exists in Leanios: #{leanios_product.name}"
            [leanios_product, false]
          else
            new_product = ::Product.create!(
              foreign_id: swiver_id,
              reference: prioritized_reference,
              name: product_data[:name],
              unit: product_data[:unit],
              is_component: true
            )

            if manufacturer_ref.present? && internal_ref.present?
              new_product.update(customer_reference: internal_ref)
            end

            if product_data['category'].present?
              category_ref = product_data['category']['id'].to_s

              category = ProductCategory.find_by(reference: category_ref)

              category ||= Integrations::Swiver::Flows::SyncCategoryToLeanios
                           .new(Apartment::Tenant.current)
                           .send(:sync_category, product_data['category'])

              if category && !new_product.product_categories.exists?(uuid: category.uuid)
                new_product.product_categories << category
                Rails.logger.info "Category #{category.name} linked to product #{new_product.name}"
              end
            end

            Rails.logger.info "Product created in Leanios: #{new_product.name}"
            [new_product, true]
          end
        end

        def create_sell_price(product, unit_price, currency)
          unit_price = unit_price.to_f
          latest_price = product.prices.where(price_type: '1').order(created_at: :desc).first

          if latest_price && float_equal?(latest_price.amount, unit_price)
            Rails.logger.info "Sell price unchanged for #{product.name} (#{unit_price}). Skipping creation."
            return latest_price
          end

          new_price = ::Price.create!(
            product: product,
            amount: unit_price,
            price_type: '1',
            currency: currency || Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency') || 'TND'
          )

          Rails.logger.info "Sell price created for product #{product.name}: #{unit_price} #{currency}"
          new_price
        end
      end
    end
  end
end
