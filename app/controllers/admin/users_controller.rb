module Admin
  class UsersController < AdminController
    before_action :find_company
    around_action :choose_tenant, only: %i[new create update show edit destroy]
    before_action :find_employee, only: %i[show edit update destroy]

    def new
      @user = @company.employees.new
    end

    def create
      @user = User.new(employees_params)
      @user.company = @company unless Rails.env.test?
      if @user.save
        redirect_to admin_company_user_path(@company, @user), notice: 'Utilisateur enregistré'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def update
      delete_password_from_params
      respond_to do |format|
        if @user.update(employees_params)
          format.html { redirect_to admin_company_user_path(@company, @user), notice: 'Utilisateur mis a jour avec succès' }
          format.json { render :show, status: :ok, location: @user }
        else
          format.html { render :edit }
          format.json { render json: @user.errors, status: :unprocessable_entity }
        end
      end
    end

    def edit; end

    def destroy
      respond_to do |format|
        if @user.destroy
          format.html { redirect_to admin_company_path(@company), notice: 'Utilisateur a été enlevé avec succès' }
          format.json { head :no_content }
        else
          format.json { render json: @user.errors, status: :unprocessable_entity }
        end
      end
    end

    def index
      @users = @company.employees.order('created_at DESC')
    end

    def show
      @transactions = @user.transactions.includes(:product, :user, :quality_checks, :batch, :transactorable, :delivery_note, :warehouse, order: [:customer]).ordred.paginate(page: params[:page], per_page: 100)
      @transactions.each { |t| t.quality_checks = t.quality_checks.select(&:assigned?) }
      @transaction_custom_props = CustomProperty.where(related_model: 'Transaction').to_a
    end

    private

    def delete_password_from_params
      return unless params[:user][:password].blank? && params[:user][:password_confirmation].blank?

      params[:user].delete(:password)
      params[:user].delete(:password_confirmation)
    end

    def employees_params
      params.require(:user).permit(:email, :firstname, :lastname, :password, :password_confirmation, :language, role_ids: [])
    end

    def find_employee
      @user = User.undeleted_user.find(params[:id])
    end

    def find_company
      @company = Company.find(params[:company_id])
    end
  end
end
