module Importers
  class CustomersImport
    include ActiveModel::Model
    require 'roo'

    attr_accessor :file, :headers, :success_imported_customers

    REQUIRED_HEADERS = %w[name contact_name email telephone].freeze

    def initialize(attributes = {})
      attributes.each { |key, value| send("#{key}=", value) }
    end

    def persisted?
      false
    end

    def open_spreadsheet
      case File.extname(file.original_filename)
      when '.csv' then Roo::CSV.new(file.path)
      when '.xls' then Roo::Excel.new(file.path, nil, :ignore)
      when '.xlsx' then Roo::Excelx.new(file.path)
      else raise "Unknown file type: #{file.original_filename}"
      end
    end

    def load_imported_customers
      spreadsheet = open_spreadsheet
      @header = spreadsheet.row(1)
      REQUIRED_HEADERS.each do |header|
        unless @header.include?(header)
          errors.add :base, "(#{header})" + I18n.t('importers.customers_import.load_imported_customers.error_note')
          return []
        end
      end

      (2..spreadsheet.last_row).map do |i|
        row = Hash[[@header, spreadsheet.row(i)].transpose]
        if row['name'].nil?
          errors.add :base, "Row (#{i}) 'name' must be present!"
          next
        end

        customer = Customer.find_by(name: row['name']) || Customer.new
        customer.attributes = row.to_hash
        customer
      end
    end

    def imported_customers
      @imported_customers ||= load_imported_customers
    end

    def save
      @success_imported_customers = 0
      imported_customers.each_with_index do |customer, index|
        if customer&.save
          @success_imported_customers += 1
        else
          next if customer.nil?

          customer.errors.full_messages.each do |msg|
            errors.add :base, "Row (#{index}) : #{msg}, #{customer.name}"
          end
        end
      end
      return false if @success_imported_customers.zero? || errors.any?

      true
    end
  end
end
