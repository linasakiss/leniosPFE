module Admin
  class FormulasController < AdminController
    before_action :find_company
    around_action :choose_tenant

    def index
      @formulas = Formula.all
    end

    def new
      @formula = Formula.new
    end

    def show
      @formula = Formula.find(params[:id])
    end

    def edit
      @formula = Formula.find(params[:id])
    end

    def create
      @formula = Formula.new(formula_params)
      if @formula.save
        redirect_to admin_company_formulas_path, notice: 'Formula has been successfully created'
      else
        render :new
      end
    end

    def update
      @formula = Formula.find(params[:id])
      respond_to do |format|
        if @formula.update(formula_params)
          format.html { redirect_to admin_company_formula_url(@company, @formula), notice: 'Formula has been successfully updated' }
          format.json { render :show, status: :ok, location: @formula }
        else
          format.html { render :edit }
          format.json { render json: @formula.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      @formula = Formula.find(params[:id])
      @formula.destroy
      redirect_to admin_company_formulas_path, notice: 'Formula has been successfully deleted'
    end

    private

    # def switch_tenant
    #   Apartment::Tenant.switch(Company.find(params[:company_id]).subdomain) do
    #     yield
    #   end
    # end

    def formula_params
      params.require(:formula).permit(:formula, :formula_type)
    end

    def find_company
      @company = Company.find(params[:company_id])
    end
  end
end
