module Importers
  class UsersImport
    include ActiveModel::Model
    require 'roo'

    attr_accessor :file, :headers, :success_imported_users

    REQUIRED_HEADERS = %w[firstname email lastname].freeze

    def initialize(attributes = {})
      attributes.each { |key, value| send("#{key}=", value) }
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

    def load_imported_users
      spreadsheet = open_spreadsheet
      @header = spreadsheet.row(1)
      REQUIRED_HEADERS.each do |header|
        unless @header.include?(header)
          errors.add :base, "(#{header})" + I18n.t('importers.users_import.load_imported_users.error_note')
          return []
        end
      end
      # header = %w[reference name].to_ary
      (2..spreadsheet.last_row).map do |i|
        row = Hash[[@header, spreadsheet.row(i)].transpose]
        next if row['email'].nil?

        user = User.undeleted_user.find_by(email: row['email']) || User.undeleted_user.new
        user.attributes = row.to_hash
        user.password = 'password' if user.password.blank?
        user.password_confirmation = 'password' if user.password_confirmation.blank?
        user
      end
    end

    def imported_users
      @imported_users ||= load_imported_users
    end

    def save
      @success_imported_users = 0
      imported_users.each_with_index do |user, index|
        if user&.save
          @success_imported_users += 1
        else
          next if user.nil?

          user.errors.full_messages.each do |msg|
            errors.add :base, "Row (#{index}) : #{msg}, #{user.email}"
          end
        end
      end
      return false if @success_imported_users.zero? || errors.any?

      true
    end
  end
end
