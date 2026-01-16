module Integrations
  module Swiver
    module Flows
      class SyncCategoryToLeanios < Base
        def call
          swiver_categories.each do |swiver_category|
            sync_category(swiver_category)
          end
          true
        end

        private

        def swiver_categories
          Integrations::Swiver::Category.all(api_key)
        rescue StandardError => e
          Rails.logger.error "Failed to fetch Swiver categories: #{e.message}"
          []
        end

        def sync_category(swiver_category)
          if ProductCategory.exists?(reference: swiver_category.id.to_s)
            Rails.logger.info "Category already synced: #{swiver_category.label}"
            return
          end

          product_category = ProductCategory.find_by(
            name: swiver_category.label,
            reference: nil
          )

          if product_category
            product_category.update_columns(reference: swiver_category.id.to_s)
            Rails.logger.info "Category reference updated: #{swiver_category.label}"
            return
          end

          ProductCategory.create!(
            name: swiver_category.label,
            reference: swiver_category.id.to_s
          )

          Rails.logger.info "Category created: #{swiver_category.label}"
        end
      end
    end
  end
end
