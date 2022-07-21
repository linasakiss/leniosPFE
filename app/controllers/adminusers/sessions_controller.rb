# frozen_string_literal: true

module Adminusers
  class SessionsController < Devise::SessionsController
    include Authentication
    layout 'admin'

    # before_action :configure_sign_in_params, only: [:create]
    before_action :find_company, only: [:new]

    # GET /resource/sign_in
    def new
      super
    end

    # POST /resource/sign_in
    def create
      return super unless Rails.env.production?

      if verify_recaptcha(model: @adminuser)
        super
      else
        redirect_to_back(fallback_location: new_adminuser_session_path, notice: notice)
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
