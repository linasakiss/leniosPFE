module Backend
  class DocumentCategoriesController < BackendController
    before_action :check_admin_permissions!
    before_action :set_category, only: %i[edit update destroy]
    def index
      @document_categories = DocumentCategory.filtred_params(params).order(created_at: :asc).paginate(page: params[:page], per_page: 50)
    end

    def new
      @document_category = DocumentCategory.new
    end

    def edit; end

    def create
      @document_category = DocumentCategory.new(document_category_params)
      respond_to do |format|
        if @document_category.save
          format.html { redirect_to document_categories_path, notice: t('.notice') }
          format.json { render :show, status: :created, location: document_categories_path }
        else
          format.html { render :new }
          format.json { render json: document_category.errors, status: :unprocessable_entity }
        end
      end
    end

    def update
      return if @document_category.name.blank?

      respond_to do |format|
        if @document_category.update(document_category_params)
          format.html { redirect_to document_categories_path, notice: t('.updated') }
          format.json { render :show, status: :ok, location: @document_categories_path }
        else
          format.html { render :edit }
          format.json { render json: @document_category.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      @document_category.destroy
      respond_to do |format|
        format.html { redirect_to document_categories_path, notice: t('.destroyed') }
        format.json { head :no_content }
      end
    end

    private

    def set_category
      @document_category = DocumentCategory.find(params[:id])
    end

    def document_category_params
      params.require(:document_category).permit(:name)
    end
  end
end
