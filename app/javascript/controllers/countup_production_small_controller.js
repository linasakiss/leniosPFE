import { Controller } from "@hotwired/stimulus";
import { CountUp } from '../src/countup';

export default class extends Controller {
  static targets = ["countProd", "countedId"];

  connect() {
      let { countProd, countLastProd, countId} = this.element.dataset;
        console.log(this.element.dataset)
      const options = {
        startVal: parseFloat(countLastProd),
        duration: 60,
      }
      var demo = new CountUp(countId, parseFloat(countProd), options);
      if (!demo.error) {
        demo.start();
      } else {
        console.error(demo.error);
      }
    }
}
