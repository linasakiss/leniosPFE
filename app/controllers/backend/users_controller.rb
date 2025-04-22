module Backend
  class UsersController < BackendController
    before_action :find_user, only: %i[show edit update history deleted_user update_avatar destroy update_password accept decline notify_admins update_roles]
    before_action :check_user_permissions, except: %i[index show]
    before_action :set_paper_trail_whodunnit

    def user_for_paper_trail
      current_user.email
    end

    def deleted_users
      @deleted_users = User.where(deleted: true)
    end

    def history
      @versions = @user.versions.includes(:item).reverse
    end

    def deleted_user
      @versions = @user.versions.includes(:item)
    end

    def new
      @user = User.new(language: @current_company.locale_lang)
    end

    def create
      @user = User.undeleted_user.new(user_params)
      if @user.save
        redirect_to @user, notice: t('.user_created')
      else
        render 'new', alert: t('.alert')
      end
    end

    def update
      delete_password_from_params
      respond_to do |format|
        if @user.update(user_params)
          format.html { redirect_to @user, notice: t('.user_updated') }
          format.json { render :show, status: :ok, location: @user }
        else
          format.html { render :edit }
          format.json { render json: @user.errors, status: :unprocessable_entity }
        end
      end
    end

    def update_roles
      delete_password_from_params
      if @user.update(user_params)
        redirect_to users_path, notice: t('.user_updated')
      else
        redirect_to users_path, alert: t('.user_not_updated')
      end
    end

    def update_avatar
      @user.avatar.purge
      image = params[:user][:avatar]
      Utils::Images::Processing.resize(image, 200)
      @user.update(avatar_params)
      redirect_to_back(fallback_location: user_path(current_user), notice: t('.notice'))
    end

    def edit; end

    def destroy
      @user.soft_delete
      respond_to do |format|
        format.html { redirect_to users_url, notice: t('.user_destroyed') }
        format.json { head :no_content }
      end
    end

    def index
      @users = User.undeleted_user.active.includes(:roles, :avatar_attachment).filtred_params(params).order('created_at DESC')
      @pending_users = User.undeleted_user.pending.includes(:portal_users).filtred_params(params).order('created_at DESC')
    end

    def show
      @transactions = @user.transactions.includes(:product, :user, :quality_checks, :batch, :transactorable, :delivery_note, :warehouse, order: [:customer]).last(10).reverse
      @transactions.each { |t| t.quality_checks = t.quality_checks.select(&:assigned?) }
      @transaction_custom_props = CustomProperty.where(related_model: 'Transaction').to_a
    end

    def update_password
      @user.change_password_flow(update_password_params)

      bypass_sign_in @user, scope: :user
      redirect_to_back(notice: t('.notice'))
    end

    def accept
      @user.update(pending: false)
      respond_to do |format|
        format.html { redirect_to users_url, notice: t('.user_accept') }
        format.json { head :no_content }
      end
    end

    def decline
      @user.destroy
      respond_to do |format|
        format.html { redirect_to users_url, notice: t('.user_decline') }
        format.json { head :no_content }
      end
    end

    def notify_admins
      @user.notify_admins_about_pending_user
      redirect_to pending_user_path, notice: t('.notice')
    end

    private

    def check_user_permissions
      check_admin_permissions! if current_user.uuid != @user&.uuid
    end

    def update_password_params
      params.require(:user).permit(:password, :password_confirmation)
    end

    def delete_password_from_params
      return unless params[:user][:password].blank? && params[:user][:password_confirmation].blank?

      params[:user].delete(:password)
      params[:user].delete(:password_confirmation)
    end

    def user_params
      params.require(:user).permit(:email, :firstname, :lastname, :password, :password_confirmation, :language, role_ids: [])
    end

    def avatar_params
      params.require(:user).permit(:avatar)
    end

    def find_user
      @user = User.find(params[:id])
    end
  end
end
