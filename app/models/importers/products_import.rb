module Importers
  class ProductsImport
    include ActiveModel::Model
    require 'roo'

    attr_accessor :file, :is_component, :is_semi_finished, :is_final_product, :success_imported_items

    def initialize(attributes = {})
      attributes.each { |reference, name| send("#{reference}=", name) }
    end

    def persisted?
      false
    end

    def open_spreadsheet
      case File.extname(file.original_filename)
      when '.csv' then CSV.read(file.path)
      when '.xls' then Roo::Excel.new(file.path, nil, :ignore)
      when '.xlsx' then Roo::Excelx.new(file.path)
      else raise "Unknown file type: #{file.original_filename}"
      end
    end

    def load_imported_items
      spreadsheet = open_spreadsheet
      # header = spreadsheet.row(1)
      header = %w[reference name code].to_ary
      (1..spreadsheet.last_row).map do |i|
        row = Hash[[header, spreadsheet.row(i)].transpose]
        next unless !row['reference'].nil? && !row['name'].nil?

        item = Product.find_by(reference: row['reference']&.to_s) || Product.new(reference: row['reference']&.to_s)

        item.name = row['name']&.to_s
        item.code = row['code']&.to_s
        item.attributes = row.to_hash
        item.is_component = is_component
        item.is_semi_finished = is_semi_finished
        item.is_final_product = is_final_product
        item
      end
    end

    def imported_items
      @imported_items ||= load_imported_items
    end

    def save
      @success_imported_items = 0
      imported_items.each_with_index do |item, index|
        if item&.save
          @success_imported_items += 1
        else
          next if item.nil?

          item.errors.full_messages.each do |msg|
            errors.add :base, "Row (#{index}) : #{msg}, #{item.name}"
          end
        end
      end

      return false if errors.any?

      true
    end
  end
end
