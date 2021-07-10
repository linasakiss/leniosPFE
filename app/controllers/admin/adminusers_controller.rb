module Admin
  class AdminusersController < AdminController
    before_action :authenticate_adminuser!
    before_action :find_adminuser, only: %i[show edit update update_avatar destroy]

    def index
      @adminusers = Adminuser.filtred_params(params).order('created_at DESC')
    end

    def find_adminuser
      @adminuser = current_adminuser
    end

    def new
      @adminuser = Adminuser.new
    end

    def create
      @adminuser = Adminuser.new(adminuser_params)
      if @adminuser.save
        redirect_to admin_adminusers_path, notice: t('.adminuser_created')
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def update
      @adminuser = Adminuser.find(params[:id])
      delete_password_from_params
      respond_to do |format|
        if @adminuser.update(adminuser_params)
          format.html { redirect_to admin_adminuser_path(@adminuser), notice: t('.adminuser_updated') }
          format.json { render :show, status: :ok, location: @adminuser }
        else
          format.html { render :edit }
          format.json { render json: @adminuser.errors, status: :unprocessable_entity }
        end
      end
    end

    def edit
      @adminuser = Adminuser.find(params[:id])
    end

    def destroy
      @adminuser = Adminuser.find(params[:id])
      respond_to do |format|
        if @adminuser.destroy
          format.html { redirect_to admin_adminusers_path notice: t('.adminuser_destroyed') }
          format.json { head :no_content }
        else
          format.json { render json: @adminuser.errors, status: :unprocessable_entity }
        end
      end
    end

    def show
      @adminuser = Adminuser.find(params[:id])
    end

    def update_avatar
      @adminuser.avatar.purge
      image = params[:adminuser][:avatar]
      Utils::Images::Processing.resize(image, 200)
      @adminuser.update(avatar_params)
      redirect_to_back(fallback_location: admin_adminuser_path(current_adminuser), notice: t('.notice'))
    end

    def avatar_params
      params.require(:adminuser).permit(:avatar)
    end

    private

    def delete_password_from_params
      return unless params[:adminuser][:password].blank? && params[:adminuser][:password_confirmation].blank?

      params[:adminuser].delete(:password)
      params[:adminuser].delete(:password_confirmation)
    end

    def adminuser_params
      params.require(:adminuser).permit(:email, :firstname, :lastname, :password, :password_confirmation)
    end
  end
end
