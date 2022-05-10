# frozen_string_literal: true

module Users
  class SessionsController < Devise::SessionsController
    include Authentication
    respond_to :html, :json, :js

    layout 'backend'

    before_action :find_company, only: [:new]

    def new
      super
      respond_to do |format|
        format.js
        format.html
        format.json
      end
    end

    # POST /resource/sign_in
    def create
      if verify_recaptcha(model: @user)
        super
      else
        redirect_to_back(fallback_location: new_user_session_path, notice: notice)
      end
    end

    # DELETE /resource/sign_out
    # def destroy
    #   super
    # end

    # protected

    # If you have extra params to permit, append them to the sanitizer.
    # def configure_sign_in_params
    #   devise_parameter_sanitizer.permit(:sign_in, keys: [:attribute])
    # end
  end
end
