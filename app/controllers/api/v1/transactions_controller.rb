module Api
  module V1
    class TransactionsController < ApiController
      before_action :decorate_transaction, only: %i[show update]

      def index
        @transactions = Transaction.filtred_params(params).all
        render json: @transactions, status: :ok
      end

      def create
        @transaction = CustomPropertyDecorator.new(Transaction.new)

        warehouse_ref = params[:warehouse_ref]
        warehouse = Warehouse.undeleted_warehouse.find_by(reference: warehouse_ref) if warehouse_ref.present?

        product_ref = params[:product_ref]
        product = Product.find_by(reference: product_ref) if product_ref.present?

        @transaction.transactorable = @current_app
        @transaction.warehouse = warehouse
        @transaction.product = product
        @transaction.assign_attributes(transaction_params.except(:batch_attributes, :product_ref, :warehouse_ref))
        if transaction_params[:batch_attributes]
          batch_number = transaction_params[:batch_attributes][:number]
          batch_ref = transaction_params[:batch_attributes][:batch_ref]
          if batch_ref.present?
            batch = Batch.find_by(reference: batch_ref)

            batch ||= Batch.create(number: batch_number, reference: batch_ref, product: product)
            @transaction.batch = batch
          end
        end
        @transaction.date = Time.zone.now if transaction_params[:date].blank?
        if @transaction.save!
          render json: @transaction.serialized, status: :ok
        else
          render json: { errors: @transaction.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update
        @transaction = Transaction.smart_find(params[:id])
        @transaction = CustomPropertyDecorator.new(@transaction)
        @transaction.transactorable = @current_app

        if @transaction.nil?
          error_info = { error: 'transaction-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          if transaction_params[:product_ref].present?
            product = Product.find_by(reference: transaction_params[:product_ref])
            @transaction.product = product if product
          end

          if transaction_params[:warehouse_ref].present?
            warehouse = Warehouse.undeleted_warehouse.find_by(reference: transaction_params[:warehouse_ref])
            @transaction.warehouse = warehouse if warehouse
          end

          if transaction_params[:batch_attributes]
            batch_ref = transaction_params[:batch_attributes][:batch_ref]
            batch_number = transaction_params[:batch_attributes][:number]

            batch = Batch.find_or_create_by(reference: batch_ref) if batch_ref

            @transaction.batch = batch if batch
            @transaction.batch.number = batch_number if batch_number

            batch.product = product if product
          end
          @transaction.update(transaction_params.except(:batch_attributes, :product_ref, :warehouse_ref))

          if @transaction.save!
            render json: @transaction.serialized, status: :ok
          else
            render json: { errors: @transaction.errors.full_messages }, status: :unprocessable_entity
          end
        end
      end

      def show
        identifier = params[:id] || params[:uuid]
        @transaction = Transaction.smart_find(identifier)
        if @transaction.nil?
          error_info = { error: 'transaction-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @transaction, status: :ok
        end
      end

      private

      def transaction_params
        params.permit(
          :uuid, :transaction_type,
          :product_ref, :quantity,
          :warehouse_ref,
          :reference,
          :transactionable_type,
          :transactionable_id, :user_id, :date,
          :transactorable_type, :transactorable_id,
          :order_id, :note,
          *custom_properties,
          :delivery_note_id, :batch_ref,
          batch_attributes: [:id, :number, :supplier_id, :expiration_date, :production_date, :product_ref, :batch_ref, *batch_custom_properties]
        )
      end

      def decorate_transaction
        @transaction = CustomPropertyDecorator.new(@transaction)
      end

      def custom_properties
        CustomProperty.where(related_model: 'Transaction').pluck(:internal_name)
      end

      def batch_custom_properties
        CustomProperty.where(related_model: 'Batch').pluck(:internal_name)
      end
    end
  end
end
