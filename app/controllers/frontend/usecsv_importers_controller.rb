module Frontend
  class UsecsvImportersController < FrontendController
    layout false
    skip_before_action :verify_authenticity_token
    # before_action :security_check
    before_action :switch_tenant_and_adminuser_check

    def import_products
      products = products_params['rows'].map do |product|
        product['created_at'] = Time.zone.now
        product['updated_at'] = Time.zone.now
        product['is_component'] = products_params.dig('metadata', 'is_component')
        product['is_semi_finished'] = products_params.dig('metadata', 'is_semi_finished')
        product['is_final_product'] = products_params.dig('metadata', 'is_final_product')
        product
      end

      result = Product.insert_all(products)
      logger.info result
      render json: {}, status: :ok
    end

    private

    def products_params
      params.require(:usecsv_importer).permit(rows: %i[reference name code], user: {}, metadata: {})
    end

    def data
      @data ||= JSON.parse(request.body.read)
    end

    def security_check
      return head(:forbidden) unless headers['WEBHOOK_SECRET'] == '02d1d433-5ae2-4da5-9967-9bdaa7f1e5df'
    end

    def switch_tenant_and_adminuser_check
      current_company = Company.find_by(subdomain: data.dig('metadata', 'subdomain'))
      return head(:forbidden) unless current_company

      Apartment::Tenant.switch! current_company.subdomain
      user = User.find_by(uuid: data.dig('user', 'userId'))
      return head(:forbidden) unless user&.has_role?(:administrator)
    end
  end
end
