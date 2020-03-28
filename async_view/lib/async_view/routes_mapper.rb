class ActionDispatch::Routing::Mapper
  def draw_async_views_routes
    controller_files = `grep -wrl "extend AsyncView::Action" --include "*.rb" app/controllers`
    controller_files.split("\n").each do |c_file|
      path = c_file.gsub!("app/controllers/", '').gsub!(".rb", '').split("/") 
      path.map{ |p| p.split("_").map(&:capitalize!).join("") }.join("::").constantize
    end
  end
end