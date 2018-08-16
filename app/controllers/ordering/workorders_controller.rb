module Ordering
  class WorkordersController < OrderingController
    def add_local_form
      @form = params[:orders_form]
      @order = params[:order]
    end
  end
end
