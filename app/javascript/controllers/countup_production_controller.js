import { Controller } from "@hotwired/stimulus";
import { CountUp } from '../src/countup';

export default class extends Controller {
  static targets = ["countRemaining", "countId"];

  connect() {
      let { countRemaining, countLastRemaining, countId} = this.element.dataset;

      const options = {
        startVal: countLastRemaining,
        duration: 60,
      }
      var demo = new CountUp(countId, parseFloat(countRemaining), options);
      if (!demo.error) {
        demo.start();
      } else {
        console.error(demo.error);
      }
    }
}
