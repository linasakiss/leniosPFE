module Importers
  class OrdersImport
    include ActiveModel::Model
    require 'roo'

    attr_accessor :file, :headers, :success_imported_orders

    REQUIRED_HEADERS = %w[Order_Ref Customer_Ref Customer_Description Delivery_Date].freeze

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

    def load_imported_orders
      spreadsheet = open_spreadsheet
      @header = spreadsheet.row(1)
      REQUIRED_HEADERS.each do |header|
        unless @header.include?(header)
          errors.add :base, "(#{header})" + I18n.t('importers.orders_import.load_imported_orders.error_note')
          return []
        end
      end

      (2..spreadsheet.last_row).map do |i|
        row = Hash[[@header, spreadsheet.row(i)].transpose]
        if row['Customer_Ref'].nil?
          errors.add :base, "Row (#{i}) 'Customer Ref' must be present!"
          next
        end
        if row['Customer_Description'].nil?
          errors.add :base, "Row (#{i}) 'Customer_Description' must be present!"
          next
        end

        if row['Delivery_Date'].nil?
          errors.add :base, "Row (#{i}) 'Delivery_Date' must be present!"
          next
        end

        order = Order.find_by(reference: row['Order_Ref']) || Order.new
        order.customer = save_customer(row)
        order.reference = row['Order_Ref']
        order.note = row['Order_Ref']
        order.duedate = row['Delivery_Date']
        order.internal = false
        order
      end
    end

    def imported_orders
      @imported_orders ||= load_imported_orders
    end

    def save_customer(row)
      customer = Customer.find_by(reference: row['Customer_Ref']) || Customer.new
      customer.name = row['Customer_Description']
      customer.reference = row['Customer_Ref']
      customer.save
      customer
    end

    def save
      @success_imported_orders = 0
      imported_orders.each_with_index do |order, index|
        if order&.save
          @success_imported_orders += 1
        else
          next if order.nil?

          order.errors.full_messages.each do |msg|
            errors.add :base, "Row (#{index}) : #{msg}, #{order.reference}"
          end
        end
      end
      return false if @success_imported_orders.zero? || errors.any?

      true
    end
  end
end
