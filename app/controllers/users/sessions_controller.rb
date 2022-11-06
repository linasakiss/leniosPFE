# frozen_string_literal: true

module Users
  class SessionsController < Devise::SessionsController
    include Authentication
    respond_to :html, :json, :js

    layout 'backend'

    before_action :find_company, only: [:new] # rubocop:disable Rails/LexicallyScopedActionFilter

    # POST /resource/sign_in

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
