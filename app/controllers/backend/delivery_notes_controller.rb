module Backend
  class DeliveryNotesController < BackendController
    require "prawn"

    before_action :set_delivery_note, except: %w[index new create]
    before_action :set_products, only: %w[new create edit update show]

    def index
      @delivery_notes = @current_company.delivery_notes.order(number: :desc).paginate(:page => params[:page], per_page: 10)
    end

    def new
      @delivery_note = @current_company.delivery_notes.new
      @transactions = @delivery_note.transactions.new
    end

    def create
      return render :new, alert: 'Une erreur s\'est produite' if check_warehouse.nil?
      @delivery_note = @current_company.delivery_notes.new(delivery_note_params)
      @delivery_note.transactions.each { |transaction| transaction.order = @delivery_note.order }
      @delivery_note.transactions.each { |transaction| transaction.warehouse = check_warehouse }
      @delivery_note.transactions.each { |transaction| transaction.date = Time.zone.now }
      respond_to do |format|
        if @delivery_note.save
          format.html { redirect_to @delivery_note, notice: 'Le bon de livraison a été créé avec succès' }
          format.json { render :show, status: :created, location: @delivery_note }
        else
          format.html { render :new }
          format.json { render json: @delivery_note.errors, status: :unprocessable_entity }
        end
      end
    end

    def show;  end

    def generate_pdf
      pdf = DeliveryNotePdf.new(@delivery_note, @current_company)
      send_data pdf.render, filename: "Bon_de_livraison_#{@delivery_note.beautiful_number}.pdf", 
                            type: "application/pdf",
                            disposition: "inline"
    end

    def edit; end

    def update
      respond_to do |format|
        if @delivery_note.update(delivery_note_params)
          @delivery_note.transactions.each { |trans| Transactions::Updater.reset_quantities(trans) if trans.changed? }
          format.html { redirect_to @delivery_note, notice: 'Le bon de livraison a été mis à jour avec succès.' }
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
        format.html { redirect_to delivery_notes_path, notice: 'Le bon de livraison a été détruit avec succès' }
        format.json { head :no_content }
      end
    end

    private

    def check_warehouse
      @current_company.warehouses.find(delivery_note_params[:warehouse_id])
    end

    def set_products
      @products = @current_company.products.where(is_final_product: true)
    end

    def delivery_note_params
      params.require(:delivery_note).permit(:order_id, :warehouse_id, :note, :number, :duedate, transactions_attributes: {})
    end

    def set_delivery_note
      @delivery_note = @current_company.delivery_notes.find(params[:id])
    end
  end
end
