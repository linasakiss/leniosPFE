module Backend
class UsersController < BackendController
before_action :find_employees, only: [:show, :edit, :update, :destroy]
    def new
      @user = @current_company.employees.new
    end

    def create
      @user = User.new(employees_params)
      if @user.save
        @current_company.employees << @user
        redirect_to @user, notice: 'user registered'
      else
        render 'new', alert: 'an error has occured'
      end
    end


    def update
    end

    def edit
    end

    def destroy
    end

    def index
      @users = @current_company.employees.order('created_at DESC')
    end

    def show

    end

  private

    def employees_params
      	params.require(:user).permit(:email, :firstname, :lastname, :password, :password_confirmation)
    end

    def find_employees
      @user = @current_company.employees.find(params[:id])
    end
  end
end
