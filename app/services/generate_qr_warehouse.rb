require 'rqrcode'

class GenerateQrWarehouse < ApplicationService
  attr_reader :warehouse

  def initialize(warehouse, subdomain)
    super()
    @warehouse = warehouse
    @subdomain = subdomain
  end

  def call
    warehouse_data = {
      id: @warehouse.id,
      uuid: @warehouse.uuid,
      name: @warehouse.name,
      reference: @warehouse.reference
    }

    qrcode = RQRCode::QRCode.new(warehouse_data.to_json)

    png = qrcode.as_png(
      bit_depth: 1,
      border_modules: 4,
      color_mode: ChunkyPNG::COLOR_GRAYSCALE,
      color: 'black',
      file: nil,
      fill: 'white',
      module_px_size: 6,
      resize_exactly_to: false,
      resize_gte_to: false,
      size: 160
    )

    image_name = SecureRandom.hex
    file_path = "tmp/#{image_name}.png"
    IO.binwrite(file_path, png.to_s)
    @warehouse.qr_code.attach(io: File.open(file_path), filename: image_name.to_s)
    File.delete(file_path) if File.exist?(file_path)
  end
end
