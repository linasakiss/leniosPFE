class Panel < ApplicationRecord
  belongs_to :dashboard

  validates :title, :css_class, :path, presence: true
  validates :path, format: { with: /\A[a-z_]*_path\Z/ }
  validate :validate_existance_path

  def validate_existance_path
    self.class.bi_report_paths.include?(path) ? true : errors.add(:path, :invalid_path)
  end

  def self.bi_report_paths
    Rails.application.routes.url_helpers.methods.grep(/_path\z/).select { |path| path.to_s.start_with?('bi_reports') }.map(&:to_s)
  end
end
