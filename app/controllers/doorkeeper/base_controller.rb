module Doorkeeper
  class BaseController < ApplicationController
    include Authentication

    before_action :find_company, unless: -> { self.class.name.start_with?('Doorkeeper::Application') }
    before_action :authenticate_user!, unless: -> { self.class.name.start_with?('Doorkeeper::Application') }
  end
end
