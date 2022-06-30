module Backend
  class UsersImportsController < BackendController
    def new
      @users_import = Importers::UsersImport.new
    end

    def create
      @users_import = Importers::UsersImport.new(users_import_params)
      if @users_import.save
        redirect_to users_path, notice: t('.notice')
      else
        redirect_to users_path, alert: t('.alert') + @users_import.errors.full_messages.join(', ')
      end
    end

    private

    def users_import_params
      params.require(:users_import).permit(:file)
    end
  end
end
