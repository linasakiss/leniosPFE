module SmartPlanner
  class Demand
    def self.add!(product)
      last = product.demand_line_items.internal_open.last
      if last
        product.demand_line_items.create(quantity: last.quantity, duedate: (last.duedate + 1.day))
      else
        product.demand_line_items.create!(quantity: 1, duedate: (Time.zone.today + 1.day))
      end
    end

    def self.update!(line_item, line_item_params)
      line_item.quantity = line_item_params[:quantity]
      line_item.duedate = line_item_params[:duedate]
      line_item.save!
    end
  end
end
