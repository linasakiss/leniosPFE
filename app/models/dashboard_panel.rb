class DashboardPanel < ApplicationRecord
  belongs_to :machine

  validates :title, :css_class, :path, presence: true
  validates :path, format: { with: /\A[a-z_]*_path\Z/ }
  validate :validate_existance_path

  def validate_existance_path
    self.class.machine_panel_paths.include?(path) ? true : errors.add(:path, :invalid_path)
  end

  def self.machine_panel_paths
    Rails.application.routes.url_helpers.methods.grep(/_path\z/).select { |path| path.to_s.start_with?('panel_') }.map(&:to_s)
  end

  def interval
    case path
    when 'panel_workorder_panel_machine_path', 'panel_machine_shape_machine_path', 'panel_quantity_control_machine_path'
      nil
    else
      60000
    end
  end
end
