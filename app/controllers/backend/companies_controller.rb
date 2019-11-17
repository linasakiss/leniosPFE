module Backend
  class CompaniesController < BackendController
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

    private

    def company_params
      params.require(:company).permit(:name, :description, :locale_lang)
    end
  end
end
