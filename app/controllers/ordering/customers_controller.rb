module Ordering
  class CustomersController < OrderingController
    before_action :set_customer, only: %i[show edit update destroy]

    def index
      @customers = @current_company.customers.filtred_params(params)
    end

    def new
      @customer = @current_company.customers.new
    end

    def create
      @customer = @current_company.customers.new(customer_params)
      if @customer.save
        redirect_to @customer, notice: 'le Client a été ajouté avec succes'
      else
        render :new, alert: 'Un Problème est survenu!'
      end
    end

    def show; end

    def edit; end

    def update
      if @customer.update(customer_params)
        redirect_to @customer, notice: 'Les informations du client ont été mis à jour avec succes'
      else
        render :edit, alert: 'Un Problème est survenue'
      end
    end

    def destroy
      if @customer.destroy
		    redirect_to customers_path, notice: 'Le client a été supprimé avec succès'
      else
        redirect_to @customer, alert: 'Un Problème est survenue'
      end
    end

    private

    def customer_params
      params.require(:customer).permit(:name, :contact_name, :telephone, :email, :note)
    end

    def set_customer
      @customer = @current_company.customers.find(params[:id])
    end
  end
end
