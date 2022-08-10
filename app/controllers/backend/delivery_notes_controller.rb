module Backend
  class DeliveryNotesController < BackendController
    require 'prawn'

    before_action :set_delivery_note, except: %w[index new create]
    before_action :set_products, only: %w[new create edit update show]

    def index
      @delivery_notes = DeliveryNote.filtred_params(params).includes(:order, :warehouse).order(number: :desc).paginate(page: params[:page], per_page: 100)
    end

    def new
      @delivery_note = DeliveryNote.new
      @transactions = @delivery_note.transactions.new
    end

    def create
      return render :new, alert: t('.alert') if warehouse.nil?

      @delivery_note = DeliveryNote.new(delivery_note_params)
      @delivery_note.transactions.each { |transaction| transaction.order = @delivery_note.order }
      @delivery_note.transactions.each { |transaction| transaction.warehouse = warehouse }
      @delivery_note.transactions.each { |transaction| transaction.date = Time.zone.now }
      @delivery_note.transactions.each { |transaction| transaction.transactorable_type = 'User' }
      @delivery_note.transactions.each { |transaction| transaction.transactorable_id = transaction.user_id }
      respond_to do |format|
        if @delivery_note.save
          format.html { redirect_to @delivery_note, notice: t('.created') }
          format.json { render :show, status: :created, location: @delivery_note }
        else
          format.html { render :new }
          format.json { render json: @delivery_note.errors, status: :unprocessable_entity }
        end
      end
    end

    def show;  end

    def generate_pdf
      file_name = "#{t('activerecord.models.delivery_note')}_#{@delivery_note.beautiful_number}.pdf"
      pdf = DeliveryNotePdf.new(@delivery_note, @current_company)
      File.delete(Rails.root.join(file_name)) if File.exist?(Rails.root.join(file_name))
      send_data pdf.render,
                filename: file_name,
                type: 'application/pdf',
                disposition: 'inline'
    end

    def edit; end

    def update
      respond_to do |format|
        if @delivery_note.update(delivery_note_params)
          @delivery_note.transactions.each { |trans| Transactions::Updater.reset_quantities(trans) if trans.changed? }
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
      @warehouse ||= Warehouse.find(delivery_note_params[:warehouse_id])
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
