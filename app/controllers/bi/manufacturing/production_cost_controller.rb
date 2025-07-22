module Bi
  module Manufacturing
    class ProductionCostController < BiController
      include BiHelper
      def index
        since = params[:since]
        till = params[:till]

        @workorders = Workorder.joins(:productions).where(status: 4, productions: { date: since..till }).includes(:product).filtred_params(params.except('till', 'since')).paginate(page: params[:page], per_page: 10)
        @workorders_grouped = @workorders.order(:duedate).group_by(&:product)

        grouping = params[:grouping] || 'month'

        group_method = case grouping
                       when 'day' then :group_by_day
                       when 'week' then :group_by_week
                       else :group_by_month
                       end

        # Group by product and then by the selected granularity (Day, Week, Month)
        @unit_costs_by_product = @workorders.group_by(&:product).transform_values do |workorders|
          workorders.public_send(group_method, &:duedate).transform_values do |period_workorders|
            period_workorders.sum do |wo|
              wo.quantity.present? && wo.quantity.positive? ? (wo.cost.to_f / wo.quantity) : 0
            end
          end
        end
      end

      def export_pdf
        since = params[:since]
        till = params[:till]
        grouping = params[:grouping] || 'month'

        # Replicate data fetching logic from index
        workorders = Workorder.joins(:productions).where(status: 4, productions: { date: since..till }).includes(:product).filtred_params(params.except('till', 'since'))

        group_method = case grouping
                       when 'day' then :group_by_day
                       when 'week' then :group_by_week
                       else :group_by_month
                       end

        unit_costs_by_product = workorders.group_by(&:product).transform_values do |wos|
          wos.public_send(group_method, &:duedate).transform_values do |period_wos|
            period_wos.sum do |wo|
              wo.quantity.present? && wo.quantity.positive? ? (wo.cost.to_f / wo.quantity) : 0
            end
          end
        end

        since_date = params[:since].presence
        till_date = params[:till].presence
        pdf = ProductionCostPdf.new(
          workorders,
          unit_costs_by_product,
          since_date,
          till_date,
          grouping,
          current_company.settings['default_currency']
        )

        send_data pdf.render,
                  filename: "production_cost_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.pdf",
                  type: 'application/pdf',
                  disposition: 'inline'
      end
    end
  end
end
