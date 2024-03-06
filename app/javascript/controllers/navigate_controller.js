import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect(){
    console.log('Hello from stimulus! Navigate controller')
  }

  to(e){
    e.preventDefault(); 

    let { url, paramKey } = e.target.dataset;
    if (paramKey) {
      let param_value = e.target.selectedOptions[0].value

      if (url.includes('?')) {
        url = url + `&${paramKey}=${param_value}`;
      } else {
        url = url + `?${paramKey}=${param_value}`;
      }
      
    } 

    this.element.src = url;
  }
}
