import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect(){
    console.log('Hello from stimulus! Navigate controller')
  }

  to(e){
    e.preventDefault(); 

    let { url, paramKey, boardSource } = e.target.dataset;
    const board_source = 'board_source';
    if (paramKey) {
      let param_value = e.target.selectedOptions[0].value

      if (boardSource){
        if (url.includes('?')) {
          url = url + `&${paramKey}=${param_value}` + `&${board_source}=${boardSource}`;
        }
        else {
          url = url + `?${paramKey}=${param_value}` + `&${board_source}=${boardSource}`;
        }
      }
      else{
        if (url.includes('?')) {
          url = url + `&${paramKey}=${param_value}`;
        } else {
          url = url + `?${paramKey}=${param_value}`;
        }
      }
    } 

    this.element.src = url;
  }

  in(e) {
    e.preventDefault();
  
    let { url, paramKey, boardSource } = e.target.dataset;
    const board_source = 'board_source';
  
    if (paramKey) {
      // Get all selected values as an array
      let param_values = Array.from(e.target.selectedOptions).map(option => option.value);
  
      // Construct the URL with all selected values
      if (boardSource) {
        if (url.includes('?')) {
          url = `${url}&${paramKey}=${param_values.join(',')}&${board_source}=${boardSource}`;
        } else {
          url = `${url}?${paramKey}=${param_values.join(',')}&${board_source}=${boardSource}`;
        }
      } else {
        if (url.includes('?')) {
          url = `${url}&${paramKey}=${param_values.join(',')}`;
        } else {
          url = `${url}?${paramKey}=${param_values.join(',')}`;
        }
      }
  
      // Update the src attribute of the element
      this.element.src = url;
    }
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
      }
      
    }
    this.element.src = url;
  }
}
