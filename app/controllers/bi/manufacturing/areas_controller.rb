module Bi
  module Manufacturing
    class AreasController < BiController
      def index
        @areas = Area.all
        @area = params[:area_id].present? ? Area.find(params[:area_id]) : @areas.first
      end

      def area_machine
        @area = Area.find(params[:id])

        respond_to do |format|
          format.turbo_stream { render partial: 'bi/manufacturing/area/area_machine', locals: { area: @area } }
          format.html
        end
      end
    end
  end
end
