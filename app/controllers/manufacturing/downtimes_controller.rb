module Manufacturing
  class DowntimesController < ManufacturingController
    before_action :find_machine, only: %i[new create new_downtime_workorder]
    before_action :find_downtime, only: %i[edit update destroy history_downtimes]
    before_action :all_downtimes
    before_action :set_paper_trail_whodunnit

    def user_for_paper_trail
      current_user.email
    end

    def deleted_downtimes
      deleted_downtime_versions = PaperTrail::Version.where(item_type: 'Downtime', event: 'destroy')
      @machine = Machine.find(params[:id])
      @deleted_downtimes = deleted_downtime_versions.select { |deleted_downtime| deleted_downtime.reify if deleted_downtime.reify.machine_id == @machine.id }
    end

    def history_downtimes
      @machine = @downtime.machine
      @downtime = Downtime.find(params[:id])
      @versions = @downtime.versions.includes(:item).reverse
    end

    def deleted_downtime
      version = PaperTrail::Version.find(params[:version_id])
      @downtime = version.reify
      @machine = @downtime.machine
      @versions = @downtime.versions.includes(:item)
    end

    def new
      @downtime = @machine.downtimes.new
      @downtime_category = DowntimeCategory.find(params[:downtime_category_id]) if params[:downtime_category_id]
      @origin_path = params[:origin_path]
      @downtime_issues = if DowntimeCategory.any?
                           if params[:downtime_category_id].present?
                             DowntimeIssue.where(downtime_category_id: params[:downtime_category_id]).order(sort: :asc)
                           elsif @downtime.downtime_category&.present?
                             @downtime.downtime_category.downtime_issues.order(sort: :asc)
                           else
                             DowntimeIssue.where(downtime_category_id: nil).order(sort: :asc)
                           end
                         else
                           DowntimeIssue.all.order(sort: :asc)
                         end
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
    end

    def new_global
      @global_downtime = Downtime.new
      @origin_path = params[:origin_path]
      @downtime_issues = DowntimeIssue.all.order(sort: :asc)
      @users = User.undeleted_user.with_any_role(:production, :production_admin)
    end

    def create_global
      @global_downtime = Downtime.new(downtime_params.merge(machine_id: 1))
      if @global_downtime.valid?
        Machine.undeleted_machine.each do |machine|
          machine.downtimes.create(downtime_params)
        end
        redirect_to production_board_path, notice: t('.notice')
      elsif params[:back_url].present?
        redirect_to params[:back_url], alert: @global_downtime.errors.full_messages.join(', ')
      end
    end

    def create
      @downtime = @machine.downtimes.new(downtime_params)
      if @downtime.duration.zero?
        hours, minutes = params[:downtime][:duration]&.split(':')&.map(&:to_i)
        if hours && minutes
          total_duration = hours + (minutes.to_f / 60.0)
          @downtime.update(duration: total_duration)
        end
      end
      if params[:downtime][:form_source] == 'new_production_operator_view_form'
        active_downtime = @machine.downtimes.find_by(status: :active)
        active_downtime&.destroy
      end
      if @downtime.save
        return redirect_to machine_path(@machine) if params[:downtime][:origin] == 'show_machine'
        return redirect_to params[:back_url], notice: t('.notice') if params[:back_url].present?

        redirect_to production_board_path, notice: t('.notice')
      else
        return redirect_to params[:back_url], alert: @downtime.errors.full_messages.join(', ') if params[:back_url].present?

        redirect_to production_board_path, alert: @downtime.errors.full_messages.join(', ')
      end
    end

    def edit
      @machine = @downtime.machine
      @downtime_category = @downtime.downtime_category
      @downtime_issues = if DowntimeCategory.any?
                           if params[:downtime_category_id].present?
                             DowntimeIssue.where(downtime_category_id: params[:downtime_category_id])
                           elsif @downtime.downtime_category&.present?
                             @downtime.downtime_category.downtime_issues.order(sort: :asc)
                           else
                             DowntimeIssue.where(downtime_category_id: nil).order(sort: :asc)
                           end
                         else
                           DowntimeIssue.all.order(sort: :asc)
                         end
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
    end

    def update
      if @downtime.update(downtime_params)
        redirect_to @downtime.machine, notice: t('.notice')
      else
        redirect_to @downtime.machine, alert: @downtime.errors.full_messages.join(', ')
      end
    end

    def destroy
      if @downtime.destroy
        if params[:path] == 'operator_view'
          redirect_to operator_view_path(params[:machine_id].to_i)
        else
          redirect_to @downtime.machine, notice: t('.notice')
        end
      else
        redirect_to @downtime.machine, alert: @downtime.errors.full_messages.join(', ')
      end
    end

    def new_downtime_workorder
      @downtime = @machine.downtimes.new
      @workorders = Workorder.all.includes(:product, order: :customer)
      @downtime_category = DowntimeCategory.find(params[:downtime_category_id]) if params[:downtime_category_id]
      @downtime_issues = if DowntimeCategory.any?
                           if params[:downtime_category_id].present?
                             DowntimeIssue.where(downtime_category_id: params[:downtime_category_id])
                           elsif @downtime.downtime_category&.present?
                             @downtime.downtime_category.downtime_issues.order(sort: :asc)
                           else
                             DowntimeIssue.where(downtime_category_id: nil).order(sort: :asc)
                           end
                         else
                           DowntimeIssue.all.order(sort: :asc)
                         end
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
    end

    private

    def find_downtime
      @downtime = Downtime.find(params[:id])
    end

    def find_machine
      @machine = Machine.find(params[:machine_id])
    end

    def all_downtimes
      @downtimes_categories = DowntimeCategory.all
    end

    def downtime_params
      params.require(:downtime).permit(:downtime_category_id, :parent_downtime_id, :child_downtime_id, :downtime_issue_id, :planned, :end_datetime, :user_id, :note, workorder_ids: []).merge(
        duration: Downtime.parse_duration_to_float(params[:duration_hours].to_f, params[:duration_minutes].to_f),
        origin: params[:downtime][:origin]
      )
    end
  end
end
