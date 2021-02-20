module AsyncHelper
  def async_view(path, css_class: nil, preloader: nil, after_success: '')
    id = generate_id
    content_tag :div, class: css_class, id: id do
      return unless path.present?

      render_async_view(path, preloader, id, after_success)
    end
  end

  def async_link_to(path, target_id: '', css_class: '', preloader: nil, after_success: '', &block)
    id = generate_id 
    link_to(path, id: id, class: css_class, remote: true) do
      instance_eval(&block)
    end +
      js_for_link(path, target_id, preloader, id, after_success)
  end

  private

  def generate_id
    SecureRandom.uuid
  end

  def render_preloader(preloader)
    render(preloader || 'async_view/preloader')
  end

  def js_for_link(path, target_id, preloader, id, after_success)
    javascript_tag(
      "var target_elem = $('##{target_id}');
       $('##{id}').click(function(){
        target_elem.html(`#{render_preloader(preloader)}`);
        #{render_js_view(path, target_id, after_success)}
       })
      "
    )
  end

  def render_async_view(path, preloader, id, after_success)
    render_preloader(preloader) +
      javascript_tag(render_js_view(path, id, after_success))
  end

  def render_js_view(path, target_id, after_success)
    if Rails.env.test?
      %{
        let asyncRequest = async () => {
          let response = await fetch('#{path}', {
            method: "GET",
            credentials: "same-origin"
          });

          let html = await response.text();
          
          $('##{target_id}').html(html);
          #{after_success};
        }
        asyncRequest();
      }
    else
      %{
        fetch('#{path}', {
          method: "GET",
          credentials: "same-origin"
        }).then(function(response) {
          return response.text();
        }).then(function(html){
          $('##{target_id}').html(html);
          #{after_success};
        }).catch(function (err) {
          console.log(err)
        })
      }
    end
  end
end
