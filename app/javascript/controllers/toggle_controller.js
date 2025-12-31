import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="toggle"
export default class extends Controller {
  static targets = ["toggle"]

  connect(){
    console.log('Toggel stimulus connected!')
  }

  toggle() {
    this.toggleTarget.classList.toggle("hidden")
  }

  show(event) {
    this.toggleTarget.classList.remove("hidden")
    event.currentTarget.classList.add("hidden")
  }
}
