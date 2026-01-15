class Company < ApplicationRecord
  include WithUUID
  include Storext.model
  store :settings, coder: JSON
  store :features, coder: JSON
  store :customized_titles, coder: JSON
  store :production_waste_titles, coder: JSON

  store_accessor :features

  EXCLUDED_SUBDOMAINS = %w[admin www administrator admins owner insights inception docs documentation api].freeze

  validates :subdomain, exclusion: { in: EXCLUDED_SUBDOMAINS,
                                     message: :not_authorized }

  validates :subdomain, format: { with: /\A[\w-]+\Z/i, allow_blank: true,
                                  message: :not_authorized }

  validates :subdomain, presence: true, uniqueness: true
  validates :name, presence: true
  validates :subscription, presence: false

  before_validation do
    self.subdomain = subdomain.to_s.downcase
  end

  # DEPRECATED ###
  has_and_belongs_to_many :employees, class_name: 'User', join_table: 'company_users'
  has_many :products, dependent: :destroy
  has_many :warehouses, dependent: :destroy
  has_many :customers, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_many :machines, dependent: :destroy
  has_many :workorders, dependent: :destroy
  has_many :productions, dependent: :destroy
  has_many :delivery_notes, dependent: :destroy
  #####

  # Subscriptions and modules management
  belongs_to :company_type
  has_many :subscriptions, dependent: :destroy

  # Other
  has_one_attached :logo

  # Portal relationships
  has_many :foreign_portals, foreign_key: :customer_id, class_name: 'Portal', inverse_of: :customer, dependent: :nullify
  has_many :portals, foreign_key: :supplier_id, inverse_of: :supplier, dependent: :destroy
  has_many :portal_orders, through: :portals
  has_many :portal_purchase_orders, through: :foreign_portals, source: :portal_orders

  # Callbacks
  after_create :create_tenant, :seed_default_data, :create_dns_record
  after_destroy :destroy_dns_record
  after_destroy :remove_tenant
  after_save :update_dns_records, if: :subdomain_changed?
  after_save :find_or_create_influx_bucket
  # after_save :create_mqtt_username

  store_attributes :settings do
    # Automation
    production_auto_sync_final_products_stock Boolean, default: false
    production_auto_sync_final_products_default_warehouse_id Integer
    production_auto_sync_raw_material_stock Boolean, default: false
    production_auto_sync_raw_material_default_warehouse_id Integer
    add_default_warehouse_batch_transaction Boolean, default: false
    add_default_warehouse_batch_transaction_warehouse_id Integer
    default_warehouse_reusable_waste Boolean, default: false
    production_auto_sync_sub_productions_products_stock Boolean, default: false
    default_reusable_waste_warehouse_id Integer
    order_step_sync_based_on_workorder_status Boolean, default: false

    # Orders / Production Board
    production_display_pending_orders_in_production_board Boolean, default: true

    # Global / General
    timezone String, default: 'Africa/Tunis'
    default_currency String, default: 'EUR'

    # Working Day hours shifting
    # Useful for BI : A customer's working day might not always finisih at 23:59
    working_day_hours_shifting Float, default: 0.0

    # OEE related
    opening_days_per_week Integer, default: 7 # logic in Oee::Calculation to be done
    opening_hours_per_day Integer, default: 24
    number_of_shifts_per_day Integer, default: 3

    # User notices and notes

    production_notice String, default: ''

    # Bi Overview Report
    reports_excluded_user_ids Array, default: []
    reports_excluded_machine_ids Array, default: []
    reports_excluded_product_category_ids Array, default: []

    # Production Report
    reports_production_quantity Boolean, default: true
    reports_production_unit_weight Boolean, default: true
    reports_production_total_weight Boolean, default: true
    reports_production_labor_time Boolean, default: true
    reports_production_consumed_articles Boolean, default: true
    reports_production_global_waste Boolean, default: true
    reports_production_non_conformity_quantity Boolean, default: true
    reports_production_non_conformity_weight Boolean, default: true
    workorder_iteration_feature Boolean, default: false
    production_report_validation_feature Boolean, default: false

    # operator view production
    operator_view_production_performances Boolean, default: false
    operator_view_quality_rate Boolean, default: false

    # Downtime planned? from DowntimeCategory
    allow_planned_downtime Boolean, default: false

    # Energy
    energy_data_unit String, default: 'Wh'
    energy_kwh_cost  Float, default: 0.0

    # Orders
    display_internal_orders Boolean, default: false

    # System Locks and validations
    system_lock_stock_postive_quantity Boolean, default: false
    system_lock_stock_orders_reservation Boolean, default: false

    # Increment Feature(manually)
    operator_view_increment_feature Boolean, default: false

    # email_reception_for_stock_limits for stock max or stock min
    email_reception_for_stock_limits Boolean, default: false
    receive_weekly_mails Boolean, default: false
    quality_recheck_feature Boolean, default: false
    expiration_date_delivery_note Boolean, default: false

    # mail_preferences
    user_email Array, default: []
    production Boolean, default: false
    stock Boolean, default: false
    orders Boolean, default: false
    supply Boolean, default: false
    iot Boolean, default: false
  end

  store_attributes :features do
    manufacturing_operator_view_feature Boolean, default: false
    out_of_shift_feature Boolean, default: false
    manufacturing_smart_planner_feature Boolean, default: false
    tracaebility_feature Boolean, default: false
    locked Boolean, default: false
    stock_picking_view_feature Boolean, default: false
    cost_feature Boolean, default: false
  end

  store_attributes :customized_titles do
    orders_title String, default: ''
    production_title String, default: ''
    inventory_title String, default: ''
    goals_title String, default: ''
    custom_title String, default: ''
    monthly_goal_rate String, default: ''
    ordered_produced_delivered String, default: ''
    daily_production String, default: ''
    production_per_operator String, default: ''
    production_per_family String, default: ''
    topdowntime String, default: ''
    title String, default: ''
  end

  store_attributes :production_waste_titles do
    # Production Customized Titles
    defective_quantity String, default: ''
    defective_weight_kg String, default: ''
    global_waste String, default: ''
    quantity String, default: ''
    batch_number String, default: ''

    areas String, default: ''
    batch String, default: ''
    expiration_date String, default: ''
    production_date String, default: ''
    batch_group String, default: ''
    expiration_date_batch_group String, default: ''
    production_date_batch_group String, default: ''
  end

  def current_active_subscription
    subscriptions.where('start_date <= ? AND end_date >= ?', Time.zone.now, Time.zone.now).last
  end

  def link
    Rails.application.routes.url_helpers.root_url(host: Rails.configuration.x.host.name, subdomain: subdomain, protocol: :https).gsub('blockbrains.solutions', Rails.configuration.x.host.name)
  end

  def create_tenant
    Apartment::Tenant.create(subdomain)
  end

  def remove_tenant
    Apartment::Tenant.drop(subdomain)
  end

  def create_dns_record
    Delayed::Job.enqueue(DNSRecordJob.new(subdomain)) if manage_cloudflare?
  end

  def destroy_dns_record
    Delayed::Job.enqueue(DNSDeleteRecordJob.new(subdomain)) if manage_cloudflare?
  end

  def update_dns_records
    if manage_cloudflare?
      Delayed::Job.enqueue(DNSRecordJob.new(subdomain))
      Delayed::Job.enqueue(DNSDeleteRecordJob.new(subdomain_was))
      Delayed::Job.enqueue(RenameSchemaJob.new(subdomain_was, subdomain))
    end
  end

  def create_roles
    Apartment::Tenant.switch(subdomain) do
      ROLES.each do |role|
        Role.find_or_create_by(name: role)
      end
    end
  end

  def seed_default_data
    create_roles
    seed_downtime_issues
  end

  def seed_downtime_issues
    Apartment::Tenant.switch(subdomain) do
      DOWNTIME_ISSUES_DEFAULTS.each do |downtime_issue|
        DowntimeIssue.find_or_create_by(slug: downtime_issue)
      end
    end
  end

  def find_or_create_influx_bucket
    return unless connected_factory

    Timeseries::InfluxModel.new(subdomain).find_or_create_bucket
  end

  def create_mqtt_username
    return unless connected_factory

    Integrations::Emqx::Client.new(ENV.fetch('MQTT_USERNAME'), ENV.fetch('MQTT_PASSWORD')).create_username({ "username": subdomain, "password": "#{subdomain} + @2022" })
  end

  private

  def manage_cloudflare?
    %w[1 true yes].include? ENV.fetch('CLOUDFLARE_MANAGE_DNS', 'false').to_s.downcase
  end
end
