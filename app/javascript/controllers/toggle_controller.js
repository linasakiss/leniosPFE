import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["toggle"]

  connect(){
    console.log('Toggel stimulus connected!')
  }

  toggle() {
    this.toggleTarget.classList.toggle("hidden")
  }
}

// HOW to USE IT

{/* 
<div data-controller="toggle">
  <button data-action="click->toggle#toggle" class="px-4 py-2 bg-blue-600 text-white rounded">
    More Details 
  </button>

  <div data-toggle-target="toggle" class="mt-4 hidden border p-4 rounded bg-gray-100">
    This is the hidden content.
  </div>
</div>
*/}