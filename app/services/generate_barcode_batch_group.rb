require 'barby'
require 'barby/barcode/code_128'
require 'barby/outputter/ascii_outputter'
require 'barby/outputter/png_outputter'
require 'mini_magick'

class GenerateBarcodeBatchGroup < ApplicationService
  attr_reader :batch_group

  def initialize(batch_group, subdomain)
    super()
    @batch_group = batch_group
    @subdomain = subdomain
  end

  def call
    barcode = Barby::Code128B.new(batch_group.code)

    png = Barby::PngOutputter.new(barcode).to_png

    image_name = SecureRandom.hex
    file_path = "tmp/#{image_name}.png"
    IO.binwrite(file_path, png.to_s)

    image = MiniMagick::Image.open(file_path)

    # Resize text size
    image.combine_options do |convert|
      convert.fill 'black'
      convert.gravity 'South'
      convert.pointsize 11 # Adjust the font size as needed
      convert.draw "text 0,-3 '#{batch_group.code}'"
    end

    final_image_path = "tmp/#{image_name}_with_text.png"

    image.write(final_image_path)

    @batch_group.barcode.attach(io: File.open(final_image_path), filename: "#{image_name}_with_text.png")
    File.delete(final_image_path) if File.exist?(final_image_path)
  end
end
