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
        warehouse = Warehouse.find_by(reference: params[:warehouse_ref]) if params[:warehouse_ref]
        product = Product.smart_find params[:product_ref] if params[:product_ref]

        @transaction.transactorable = @current_app
        @transaction.warehouse = warehouse
        @transaction.product = product
        @transaction.assign_attributes(transaction_params)
        if transaction_params[:batch_attributes]
          if transaction_params[:batch_attributes][:number].blank?
            @transaction.batch.number = @transaction.batch.number_from_id
          else
            @transaction.batch = Batch.find_by(number: transaction_params[:batch_attributes][:number])
          end
        end
        @transaction.batch.product = @transaction.product if @transaction.batch
        @transaction.date = Time.zone.now if transaction_params[:date].blank?
        if @transaction.save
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
        elsif @transaction.update(transaction_params)

          render json: @transaction.serialized, status: :ok
        else
          render json: { errors: @transaction.errors.full_messages }, status: :unprocessable_entity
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
          :product_id, :quantity,
          :warehouse_id,
          :reference,
          :transactionable_type,
          :transactionable_id, :user_id, :date,
          :transactorable_type, :transactorable_id,
          :order_id, :note,
          *custom_properties,
          :delivery_note_id, :batch_id,
          batch_attributes: %i[id number supplier_id expiration_date production_date product_id]
        )
      end

      def decorate_transaction
        @transaction = CustomPropertyDecorator.new(@transaction)
      end

      def custom_properties
        CustomProperty.where(related_model: 'Transaction').pluck(:internal_name)
      end
    end
  end
end
