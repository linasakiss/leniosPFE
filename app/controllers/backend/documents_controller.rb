module Backend
  class DocumentsController < BackendController
    before_action :check_admin_permissions!
    before_action :set_document_category

    def index
      @documents = @category.documents.filtred_params(params).order(created_at: :asc).paginate(page: params[:page], per_page: 50)
    end

    def new
      @document = @category.documents.build
    end

    def create
      @document = @category.documents.build(document_params)
      respond_to do |format|
        if @document.save
          format.html { redirect_to document_category_documents_path(@category), notice: t('.notice') }
          format.json { render :index, status: :created, location: document_category_documents_path(@category) }
        else
          format.html { render :new }
          format.json { render json: @document.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      Document.find(params[:id]).destroy
      respond_to do |format|
        format.html { redirect_to document_category_documents_path(@category), notice: t('.destroyed') }
        format.json { head :no_content }
      end
    end

    def preview_document_pdf; end

    private

    def set_document_category
      @category = DocumentCategory.find(params[:document_category_id])
    end

    def document_params
      params.require(:document).permit(:title, :file)
    end
  end
end
