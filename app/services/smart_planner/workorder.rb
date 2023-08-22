module SmartPlanner
  class Workorder
    def self.add!(product)
      last = product.workorders.includes(:order).internal.where.not(machine_id: nil).order('orders.duedate').last
      if last
        o = Order.create(duedate: (last.duedate + 1.day), internal: true, note: (last.duedate + 1.day).strftime('%F'))
        o.workorders.create(product: product, internal: true, machine: last.machine, quantity: last.quantity, step: last&.machine&.machine_next_available_step)
      else
        machine = product&.default_operation&.operations_machines&.first&.machine || Machine.undeleted_machine.first
        o = Order.create(duedate: Time.zone.now.end_of_day, internal: true, note: Time.zone.now.strftime('%F'))
        o.workorders.create(product: product, internal: true, machine: machine, quantity: 1, step: machine.machine_next_available_step)
      end
    end

    def self.update!(workorder, workorder_params)
      workorder.quantity = workorder_params[:quantity] if workorder.internal
      workorder.machine_id = workorder_params[:machine_id]
      workorder.order.update!(duedate: workorder_params[:duedate]) if workorder_params[:duedate] && workorder.internal
      workorder.save!
    end
  end
end
