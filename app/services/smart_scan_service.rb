class SmartScanService
  def initialize(value)
    @value = value
  end

  def call
    return decode_json if json?
    return decode_gs1 if gs1_128?
    return find_warehouse if warehouse_id?

    find_product
  end

  def find_product
    product = Product.find_by(code: @value.sub(/\A0+/, ''))
    return { product_code: product.code } if product

    { foreign_number: @value }
  end

  def gs1_128?
    parsed_gs1.instance_values['params_order'].count.positive?
  end

  def json?
    return false unless @value&.include?('{') && @value&.include?('}')

    parsed_json
    true
  rescue JSON::ParserError
    false
  end

  def warehouse_id?
    return false if @value.nil?

    @value.is_a?(String) || @value.is_a?(Numeric)
  end

  def parsed_json
    @parsed_json ||= JSON.parse(@value)
  end

  def parsed_gs1
    @parsed_gs1 ||= GS1::Barcode::Healthcare.from_scan(@value)
  end

  def decode_json
    {
      product_code: parsed_json['code'] || parsed_json['product_code'] || parsed_json['gtin'],
      expiration_date: parsed_json['expiration_date'] ? Date.parse(parsed_json['expiration_date']) : '',
      production_date: parsed_json['production_date'] ? Date.parse(parsed_json['production_date']) : '',
      quantity: parsed_json['qty'] || parsed_json['quantity'] || parsed_json['Qty']
    }.merge(find_lot(parsed_json['batch_number'] || parsed_json['lot'] || parsed_json['lot_number'] || parsed_json['batch']))
  end

  def decode_gs1
    {
      product_code: parsed_gs1.gtin&.data&.sub(/\A0+/, ''),
      expiration_date: parsed_gs1.expiration_date&.data ? Date.parse(parsed_gs1.expiration_date&.data) : ''
    }.merge(find_lot(parsed_gs1.batch&.data))
  end

  def find_warehouse
    warehouse = Warehouse.undeleted_warehouse.find_by(uuid: @value) || Warehouse.undeleted_warehouse.find_by(id: @value.sub(/\A0+/, ''))

    if warehouse
      { warehouse_id: warehouse.id, warehouse_name: warehouse.name }
    else
      { foreign_number: @value }
    end
  end

  private

  def find_lot(number)
    return { foreign_number: @value } if number.blank?

    lot = number.include?('G') ? BatchGroup.find_by(number: number) : Batch.find_by(number: number)
    return { lot: number } if lot

    { foreign_number: number }
  end
end
