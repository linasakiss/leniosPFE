module Backend
  class UsersController < BackendController
    before_action :find_employees, only: [:show, :edit, :update, :destroy]

    def new
      @user = User.new
    end

    def create
      @user = User.new(user_params)
      if @user.save
        redirect_to @user, notice: 'Utilisateur enregistré'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def update
      respond_to do |format|
        if @user.update(user_params)
          format.html { redirect_to @user, notice: 'Utilisateur mis a jour avec succès' }
          format.json { render :show, status: :ok, location: @user }
        else
          format.html { render :edit }
          format.json { render json: @user.errors, status: :unprocessable_entity }
        end
      end
    end

    def edit; end

    def destroy
      @user.destroy
      respond_to do |format|
        format.html { redirect_to users_url, notice: 'Utilisateur enlevé avec succès' }
        format.json { head :no_content }
      end
    end

    def index
      @users = User.order('created_at DESC')
    end

    def show; end

    private

    def user_params
      params.require(:user).permit(:email, :firstname, :lastname, :password, :password_confirmation)
    end

    def find_employees
      @user = User.find(params[:id])
    end
  end
end
