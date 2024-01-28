import { Controller } from "@hotwired/stimulus";
import { CountUp } from '../src/countup';

export default class extends Controller {
  static targets = ["producedQuantity", "countupId"];

  connect() {
      let { countupProducedquantity, countupLastProducedQuantity, countupId} = this.element.dataset;
        console.log(this.element.dataset)


      const options = {
        startVal: parseFloat(countupLastProducedQuantity),
        duration: 65,
      }
      var demo = new CountUp(countupId, parseFloat(countupProducedquantity), options);
      if (!demo.error) {
        demo.start();
      } else {
        console.error(demo.error);
      }
    }
}
