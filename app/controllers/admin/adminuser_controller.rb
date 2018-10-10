module Admin
  class AdminuserController < AdminController
    layout 'backend'
    before_action :authenticate_adminuser!
    before_action :find_adminuser

    def find_adminuser
      @adminuser = current_adminuser
    end
  end
end
