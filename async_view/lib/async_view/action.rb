module AsyncView
  module Action
    def async_action(name, name_space: self.to_s.underscore.gsub("_controller", '') , &block)
      define_method name do
        self.instance_eval &block
        render layout: false
      end

      Rails.application.routes.draw do
        get "async/#{name_space}/#{name}", to: "#{name_space}##{name}"
      end
    end
  end
end
