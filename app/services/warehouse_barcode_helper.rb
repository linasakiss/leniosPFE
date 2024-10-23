module WarehouseBarcodeHelper
  @generated_codes = Set.new

  def self.gs1_ean_128_code
    warehouse_code = ''
    random_code = nil

    loop do
      random_code = rand(0o000..9999).to_s.rjust(4, '0')
      break unless @generated_codes.include?(random_code)
    end

    @generated_codes.add(random_code)
    warehouse_code += random_code.to_s

    warehouse_code.strip
  end
end
