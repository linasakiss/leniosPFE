module Backend
  class AppsController < BackendController
    before_action :set_app, only: %i[show edit update destroy]
    before_action :check_admin_permissions!

    def index
      @apps = App.filtred_params(params).order(created_at: :asc).paginate(page: params[:page], per_page: 10)
    end

    def show; end

    def new
      @app = App.new
    end

    def edit; end

    def create
      @app = current_user.apps.new(app_params)
      @app.name.strip if @app.name.present?
      respond_to do |format|
        if @app.save
          format.html { redirect_to apps_path, notice: t('.notice') }
          format.json { render :show, status: :created, location: apps_path }
        else
          format.html { render :new }
          format.json { render json: @app.errors, status: :unprocessable_entity }
        end
      end
    end

    def update
      @app.name.strip if @app.name.present?
      respond_to do |format|
        if @app.update(app_params)
          format.html { redirect_to apps_path, notice: t('.updated') }
          format.json { render :show, status: :ok, location: @app }
        else
          format.html { render :edit }
          format.json { render json: @app.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      @app.destroy
      respond_to do |format|
        format.html { redirect_to apps_path, notice: t('.destroyed') }
        format.json { head :no_content }
      end
    end

    private

    def set_app
      @app = App.find(params[:id])
    end

    def app_params
      params.require(:app).permit(:name)
    end
  end
end
