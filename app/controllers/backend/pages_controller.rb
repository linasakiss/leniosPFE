module Backend
  class PagesController < BackendController
    def index
      find_and_redirect_to_user_landing_page
    end

    def operator_page
      @workorders = Workorder.includes(:product, :machine).where(user: current_user).where.not(machine_id: nil)
    end

    private

    def find_and_redirect_to_user_landing_page
      return production_operator_landing_page if current_user.has_role? :production
      return redirect_to stock_operator_view_path if current_user.has_role?(:stock) && (current_user.roles.count == 1)
    end

    def production_operator_landing_page
      @workorders = Workorder.where(user: current_user).where.not(machine_id: nil)
      if @workorders.map(&:machine_id).uniq.length == 1
        redirect_to operator_view_path(@workorders.first.machine_id)
      else
        redirect_to operator_page_path
      end
    end
  end
end
