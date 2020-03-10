module Utils
  module Images
    class Processing
      def self.resize(image, target_width, condition = 0)
        mini_image = MiniMagick::Image.new(image.tempfile.path)
        ratio = mini_image.width.to_f / target_width.to_f
        mini_image.resize "#{target_width}x#{mini_image.height / ratio}!" if mini_image.width > condition
      end
    end
  end
end
