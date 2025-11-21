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
      preload_batches_data
      @warehouse = Warehouse.find(params[:warehouse_id]) if params[:warehouse_id].present?
      if params[:order_id].present?
        @delivery_note.order_id = params[:order_id]
        demand_line_items = @delivery_note.order.demand_line_items
        @products = Product.where(id: demand_line_items.pluck(:product_id))
        preload_batches_data(@products.pluck(:id))
        demand_line_items.each do |dli|
          @delivery_note.transactions.build(product_id: dli.product_id, quantity: dli.quantity)
        end
      else
        preload_batches_data
      end

      @delivery_note_transaction = @delivery_note.transactions.build if @delivery_note.transactions.empty?

      @transactions = @delivery_note.transactions
    end

    def create
      @delivery_note = DeliveryNote.new(delivery_note_params)
      warehouse_value = warehouse
      current_time = Time.zone.now

      if params[:delivery_note][:transactions_attributes].present?
        params[:delivery_note][:transactions_attributes].each do |_, t_attr|
          transaction = @delivery_note.transactions.find { |tx| tx.product_id.to_s == t_attr[:product_id].to_s && tx.batch_id.to_s == t_attr[:batch_id].to_s }
          next unless transaction

          transaction.order = @delivery_note.order
          transaction.warehouse = warehouse_value
          transaction.date = current_time
          transaction.transactorable_type = 'User'
          transaction.transactorable_id = transaction.user_id

          if t_attr[:expiration_date].present? && transaction.batch.present?
            transaction.batch.expiration_date = t_attr[:expiration_date]
            transaction.batch.save
          end
        end
      end

      respond_to do |format|
        if @delivery_note.save
          format.html { redirect_to @delivery_note, notice: t('.created') }
          format.json { render :show, status: :created, location: @delivery_note }
        else
          preload_batches_data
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
      preload_batches_data
    end

    def update
      respond_to do |format|
        if @delivery_note.update(delivery_note_params)
          if params[:delivery_note][:transactions_attributes].present?
            params[:delivery_note][:transactions_attributes].each do |_, t_attr|
              transaction = @delivery_note.transactions.find { |tx| tx.id.to_s == t_attr[:id].to_s }
              next unless transaction

              if t_attr[:expiration_date].present? && transaction.batch.present?
                transaction.batch.update(expiration_date: t_attr[:expiration_date])
              end
            end
          end

          format.html { redirect_to @delivery_note, notice: t('.updated') }
          format.json { render :show, status: :ok, location: @product }
        else
          preload_batches_data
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
      params.require(:delivery_note).permit(
        :order_id, :warehouse_id, :note, :number, :duedate,
        transactions_attributes: %i[id product_id batch_id quantity transaction_type user_id warehouse_id _destroy]
      )
    end

    def set_delivery_note
      @delivery_note = DeliveryNote.find(params[:id])
    end

    def preload_batches_data(product_ids = nil)
      @batches = Batch.includes(:product, :supplier, transactions: :warehouse).where(product_id: product_ids || @products.pluck(:id))
      allocated_sums = AllocatedProduct.where(batch_id: @batches.pluck(:id)).where('created_at > ?', 4.months.ago).group(:batch_id).sum(:quantity)

      @batches.each do |batch|
        batch.define_singleton_method(:allocated_sum) { allocated_sums[batch.id] || 0 }
      end
    end
  end
end
