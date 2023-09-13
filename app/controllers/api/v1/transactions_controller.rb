module Api
  module V1
    class TransactionsController < ApiController
      before_action :find_transactorable, only: %i[create]

      def index
        @transactions = Transaction.filtred_params(params).all
        render json: @transactions, status: :ok
      end

      def create
        @transaction = Transaction.new(transaction_params)
        @transaction.transactorable = @transactorable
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
          render json: @transaction, status: :created
        else
          render json: { errors: @transaction.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update
        @transaction = Transaction.smart_find(params[:id])

        if @transaction.nil?
          error_info = { error: 'transaction-not-found' }
          render json: error_info.to_json, status: :not_found
        elsif @transaction.update(transaction_params)
          render json: @transaction, status: :ok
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
        params.require(:transaction).permit(
          :uuid, :transaction_type,
          :product_id, :quantity,
          :warehouse_id,
          :transactionable_type,
          :transactionable_id, :user_id, :date,
          :transactorable_type, :transactorable_id,
          :order_id, :note,
          :delivery_note_id, :batch_id,
          batch_attributes: %i[id number supplier_id expiration_date production_date product_id]
        )
      end

      # #To refactor those methods
      def find_transactorable
        @klass = transaction_params[:transactorable_type].capitalize.constantize
        @transactorable = @klass.find(transaction_params[:transactorable_id])
      end
    end
  end
end
