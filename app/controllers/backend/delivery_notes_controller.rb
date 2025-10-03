module Backend
  class DeliveryNotesController < BackendController
    require 'prawn'

    before_action :set_delivery_note, except: %w[index new create]
    before_action :set_products, only: %w[new create edit update show]

    def index
      @delivery_notes = DeliveryNote.filtred_params(params).includes(:warehouse, order: :customer).order(number: :desc).paginate(page: params[:page], per_page: 100)
    end

    def new
      @delivery_note = DeliveryNote.new
      @transactions = @delivery_note.transactions.new
      @batches = Batch.includes(:product, :supplier, transactions: :warehouse).left_joins(:allocated_products).where('allocated_products.created_at > ?', 1.month.ago)
    end

    def create
      @delivery_note = DeliveryNote.new(delivery_note_params)
      warehouse_value = warehouse
      current_time = Time.zone.now

      @delivery_note.transactions.each do |transaction|
        transaction.order = @delivery_note.order
        transaction.warehouse = warehouse_value
        transaction.date = current_time
        transaction.transactorable_type = 'User'
        transaction.transactorable_id = transaction.user_id
      end

      respond_to do |format|
        if @delivery_note.save
          format.html { redirect_to @delivery_note, notice: t('.created') }
          format.json { render :show, status: :created, location: @delivery_note }
        else
          @batches = Batch.includes(:product, :supplier, transactions: :warehouse).left_joins(:allocated_products).where('allocated_products.created_at > ?', 1.month.ago)
          format.html { render :new }
          format.json { render json: @delivery_note.errors, status: :unprocessable_entity }
        end
      end
    end

    def show
      @transactions = @delivery_note.transactions.includes(:product, :user, :quality_checks, :batch, :transactorable, :delivery_note, :warehouse, order: [:customer])
      @transactions.each { |t| t.quality_checks = t.quality_checks.select(&:assigned?) }
      @transaction_custom_props = CustomProperty.where(related_model: 'Transaction').to_a
    end

    def generate_pdf
      file_name = "#{t('activerecord.models.delivery_note')}_#{@delivery_note.beautiful_number}.pdf"
      pdf = DeliveryNotePdf.new(@delivery_note, @current_company)
      File.delete(Rails.root.join(file_name)) if File.exist?(Rails.root.join(file_name))
      send_data pdf.render,
                filename: file_name,
                type: 'application/pdf',
                disposition: 'inline'
    end

    def edit
      @batches = Batch.includes(:product, :supplier, transactions: :warehouse).left_joins(:allocated_products).where('allocated_products.created_at > ?', 1.month.ago)
    end

    def update
      respond_to do |format|
        if @delivery_note.update(delivery_note_params)
          format.html { redirect_to @delivery_note, notice: t('.updated') }
          format.json { render :show, status: :ok, location: @product }
        else
          format.html { render :edit }
          format.json { render json: @delivery_note.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      @delivery_note.destroy
      respond_to do |format|
        format.html { redirect_to delivery_notes_path, notice: t('.destroyed') }
        format.json { head :no_content }
      end
    end

    private

    def warehouse
      @warehouse ||= Warehouse.find_by(id: delivery_note_params[:warehouse_id])
    end

    def set_products
      @products = Product.where(is_final_product: true)
    end

    def delivery_note_params
      params.require(:delivery_note).permit(:order_id, :warehouse_id, :note, :number, :duedate, transactions_attributes: {})
    end

    def set_delivery_note
      @delivery_note = DeliveryNote.find(params[:id])
    end
  end
end
