module Manufacturing
  class ApsController < ManufacturingController
    include ActionView::RecordIdentifier

    before_action :set_workorder, except: %i[board machine_lane mrp export_xlsx export_pdf]
    def board
      displayed_steps = @current_company.production_display_pending_orders_in_production_board ? %w[pending production] : %w[production]
      workorders = Workorder.includes({ order: :customer }, { product: :picture_attachment }, :machine).where(machine_id: nil)
      @open_workorders = workorders.where(orders: { step: displayed_steps }, parent_uuid: nil).order('orders.duedate').reject(&:complete?)
      @machines = Machine.undeleted_machine.order(:sort).all
      @users = User.undeleted_user.with_any_role(:production, :production_admin)
    end

    def update
      respond_to do |format|
        format.html do
          if workorder_params[:machine_id].blank?
            redirect_to board_aps_path, alert: t('.select_machine_to_start_production')
          else
            @workorder.update(workorder_params)
            redirect_to board_aps_path(anchor: dom_id(@workorder.machine))
          end
        end
        format.js do
          @workorder.update(workorder_params)
        end
      end
    end

    def set_workorder_to_waiting
      return redirect_to board_aps_path(anchor: dom_id(@workorder)) unless @workorder.machine

      if @workorder.production?
        @workorder.stopping!
      else
        @workorder.to_pending!
      end
      redirect_to board_aps_path(anchor: dom_id(@workorder))
    end

    def machine_lane
      @machine = Machine.undeleted_machine.find(params[:id])

      render partial: 'machine_lane'
    end

    def mrp
      @workorders = Workorder.includes(:order).where(id: params[:workorder_ids]).order('orders.duedate ASC')
      @workorders_mrp = @workorders.mrp
      @global_mrp = @workorders.global_mrp
    end

    def export_xlsx
      @workorders = Workorder.includes(:order).where(id: params[:workorder_ids]).order('orders.duedate ASC')
      @workorders_mrp = @workorders.mrp
      @global_mrp = @workorders.global_mrp

      xlsx_content = MrpXlsx.new(@workorders_mrp, @global_mrp).generate
      send_data xlsx_content,
                filename: "mrp_#{Time.zone.now.strftime('%Y%m%d_%H%M%S')}.xlsx",
                type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                disposition: 'attachment'
    end

    def export_pdf
      @workorders = Workorder.includes(:order)
                             .where(id: params[:workorder_ids].uniq)
                             .order('orders.duedate ASC')
      @workorders_mrp = @workorders.mrp
      @global_mrp = @workorders.global_mrp

      pdf_content = MrpPdf.new(@workorders_mrp, @global_mrp).generate

      send_data pdf_content,
                filename: "mrp_#{Time.zone.now.strftime('%Y%m%d_%H%M%S')}.pdf",
                type: 'application/pdf',
                disposition: 'inline'
    end

    private

    def set_workorder
      @workorder = Workorder.includes(:order, product: :final_product_associations).find(params[:id])
    end

    def workorder_params
      params.require(:workorder).permit(:machine_id, :user_id, :quantity, :product_id, :internal, :order_id, :defective_quantity, :parent_uuid, :planned_start_datetime, :planned_finish_datetime, :planned_quantity)
    end
  end
end
