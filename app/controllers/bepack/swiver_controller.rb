module Bepack
  class SwiverController < BepackController
    def index; end

    def new_invoice; end

    def new_delivery; end

    def create_transaction
      @transactions = []
      params[:transactions].each do |transaction|
        product = @current_company.products.find_by(name: transaction[1].permit(:product_name)[:product_name])
        begin
          # Warehouse decision here
          warehouse = product.warehouses.first

          @transactions << warehouse.transactions.create!(product: product,
                                                          quantity: transaction[1].permit(:quantity)[:quantity],
                                                          transaction_type: 'out',
                                                          note: 'Swiver Bon Livraison/Facture N',
                                                          user_id: current_user.id)
          product.prices.create(price_type: 'sell', amount: transaction[1].permit(:price)[:price])
          product.prices.create(price_type: 'buy', amount: product.buy_price)
        rescue
          respond_to do |format|
            format.js do
              @message = "!! Une Erreur s'est produite, veuillez verifier et ajouter les sortie de Stocks manuellement sur Bivision.cloud !!"
              return render status: 422, data: @message
            end
          end
        end
      end

      respond_to do |format|
        format.js do
          @message = 'Sorties de stock on été synchronisées avec success sur BiVision Cloud!'
          return render json: @transactions.map(&:id), status: 200, data: @message
        end
      end
    end

    def update_transactions
      transction_ids = params[:transactions]
      invoice_number = params[:invoice_nr]
      transction_ids.each do |id|
        transaction = Transaction.find(id)
        transaction.update!(note: "Swiver Bon Livraison/Facture N #{invoice_number}") if transaction.warehouse.company == @current_company
      end
    end
  end
end
