module Backend
  class CompaniesController < BackendController
    access_control do
      allow logged_in, only: %i[show]
      allow :administrator, only: %i[new edit update update_settings update_logo reinitialize costum_update_title customized_title]
    end

    def show
      @subscriptions = Subscription.where(company_id: params[:id])
    end

    def edit; end

    def update
      if @current_company.update(company_params)
        redirect_to company_path(@current_company), notice: t('.notice')
      else
        render 'edit', alert: t('.alert')
      end
    end

    def update_settings
      if @current_company.update(company_params)
        redirect_to_back(fallback_location: company_path(@current_company), notice: t('.notice'))
      else
        render 'edit', alert: t('.alert')
      end
    end

    def update_logo
      @current_company.logo.purge
      image = params[:company][:logo]
      Utils::Images::Processing.resize(image, 500)
      @current_company.update(logo_params)
      redirect_to_back(fallback_location: company_path(@current_company), notice: t('.notice'))
    end

    def reinitialize
      return redirect_to root_path, alert: t('.Permission_Denied') unless @current_company.company_type.name == 'education'

      account_reinitilizer = AccountUtils::Reinitializer.new(@current_company)
      account_reinitilizer.destroy_old_data
      account_reinitilizer.seed_basic_data

      redirect_to root_path, notice: t('.Reinitializing_data_is_done_successfully')
    end

    def costum_update_title
      @current_company = Company.find(params[:id])
      @key = params[:key]
    end

    def customized_title
      @current_company.update(company_params)
      redirect_to request.referer, notice: t('.notice')
    end

    private

    def logo_params
      params.require(:company).permit(:logo)
    end

    def company_params
      params.require(:company).permit(
        :name,
        :description,
        :locale_lang,
        :email,
        :phone_number,
        :address,
        :production_notice,
        :default_currency,
        :reports_production_unit_weight,
        :reports_production_total_weight,
        :reports_production_labor_time,
        :reports_production_consumed_articles,
        :reports_production_global_waste,
        :reports_production_non_conformity_quantity,
        :reports_production_non_conformity_weight,
        :operator_view_production_performances,
        :operator_view_quality_rate,
        :energy_data_unit,
        :energy_kwh_cost,
        :production_auto_sync_sub_productions_products_stock,
        :allow_planned_downtime,
        :operator_view_increment_feature,
        :workorder_iteration_feature,
        :production_report_validation_feature,
        :email_reception_for_stock_limits,
        :quality_recheck_feature,
        :expiration_date_delivery_note,
        :stock_picking_view_feature,
        *customized_titles,
        *production_waste_titles,
        reports_excluded_user_ids: [],
        reports_excluded_machine_ids: [],
        reports_excluded_product_category_ids: []
      )
    end

    def customized_titles
      @current_company.customized_titles.keys
    end

    def production_waste_titles
      @current_company.production_waste_titles.keys
    end
  end
end
