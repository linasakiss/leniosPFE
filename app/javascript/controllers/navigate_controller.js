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

  on(e){
    e.preventDefault(); 

    let { url, requiredQuantity,associationId } = e.target.dataset;
    const required_quantity = 'required_quantity';
    const association_id = 'association_id';
    if (required_quantity) {

      if (url.includes('?')) {
        url = url + `&${required_quantity}=${requiredQuantity}` + `&${association_id}=${associationId}`;
      } else {
        url = url + `?${required_quantity}=${requiredQuantity}` + `&${association_id}=${associationId}`;
        alert('the scale api does not respond');
      }
      
    }
    this.element.src = url;
  }
}
