module BatchBarcodeHelper
  def gs1_ean_128_code
    batch_code = ''

    if product.code.present?
      batch_code += "(01)#{product.code.rjust(14, '0')}"
    end

    if expiration_date.present?
      batch_code += "(17)#{expiration_date.strftime('%y%m%d')}"
    end

    if number.present?
      batch_code += "(10)#{number} "
    end

    if production_date.present?
      batch_code += "(11)#{production_date.strftime('%y%m%d')}"
    end

    batch_code.strip
  end
end
