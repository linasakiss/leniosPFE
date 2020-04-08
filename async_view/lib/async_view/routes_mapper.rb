class ActionDispatch::Routing::Mapper
  def draw_async_views_routes
    controller_files = `grep -wrl "extend AsyncView::Action" --include "*.rb" app/controllers`
    controller_files.split("\n").each do |c_file|
      load c_file
    rescue Bootsnap::LoadPathCache::FallbackScan
      next
    end
  end
end