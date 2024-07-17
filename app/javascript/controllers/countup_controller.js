import { Controller } from "@hotwired/stimulus";
import { CountUp } from '../src/countup';

export default class extends Controller {
  static targets = ["producedQuantity", "dashboardProducedQuantity", "qtyUp","countupId", "countRemaining", "countId", "countProd", "countedId", "defectiveQtyUp", "dashboardDefectiveQuantity"];

  connect() {
    const {
      countupDashboardProducedQuantity,
      countupDashboardLastProducedQuantity,
      countupDashboardDefectiveQuantity,
      countupDashboardLastDefectiveQuantity,
      countupDefectiveQtyUp,
      countRemaining,
      countProd,
      countLastProd,
      countLastRemaining,
      countupProducedquantity,
      countupLastProducedQuantity,
      countId,
      countupId,
      countupQtyUp
    } = this.element.dataset;

    if (countupId && countupProducedquantity && countupLastProducedQuantity ) {
      const options = {
        startVal: parseFloat(countupLastProducedQuantity),
        duration: 65,
      };
      const countupDashboard = new CountUp(countupId, parseFloat(countupProducedquantity), options);
      if (!countupDashboard.error) {
        countupDashboard.start();
      } else {
        console.error(countupDashboard.error);
      }
    }

    if (countId && countRemaining && countLastRemaining) {
      const options1 = {
        startVal: parseFloat(countLastRemaining),
        duration: 65,
      };
      const countupProduction = new CountUp(countId, parseFloat(countRemaining), options1);
      if (!countupProduction.error) {
        countupProduction.start();
      } else {
        console.error(countupProduction.error);
      }
    }

    if (countId && countProd && countLastProd) {
      var duration = (countProd - countLastProd) > 40 ? 5 : 65;
      duration = (countProd - countLastProd) === 1 ? 1 : duration;

      const options2 = {
        startVal: parseFloat(countLastProd),
        duration: duration,
      };
      const countupProduction2 = new CountUp(countId, parseFloat(countProd), options2);
      if (!countupProduction2.error) {
        countupProduction2.start();
      } else {
        console.error(countupProduction2.error);
      }
    }

    if (countupQtyUp && countupDashboardProducedQuantity && countupDashboardLastProducedQuantity) {
      const options3 = {
        startVal: parseFloat(countupDashboardLastProducedQuantity),
        duration: 65,
      };
      const countupDashboard2 = new CountUp(countupQtyUp, parseFloat(countupDashboardProducedQuantity), options3);
      if (!countupDashboard2.error) {
        countupDashboard2.start();
      } else {
        console.error(countupDashboard2.error);
      }
    }

    if (countupDefectiveQtyUp && countupDashboardLastDefectiveQuantity && countupDashboardDefectiveQuantity) {
      console.log(countupDashboardDefectiveQuantity, countupDashboardLastDefectiveQuantity, countupDefectiveQtyUp)
      const options4 = {
        startVal: parseFloat(countupDashboardLastDefectiveQuantity),
        duration: 65,
      };
      const countupDashboard3 = new CountUp(countupDefectiveQtyUp, parseFloat(countupDashboardDefectiveQuantity), options4);
      if (!countupDashboard3.error) {
        countupDashboard3.start();
      } else {
        console.error(countupDashboard3.error);
      }
    }
  }
}
