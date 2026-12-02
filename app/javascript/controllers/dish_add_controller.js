// app/javascript/controllers/dish_add_controller.js
import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["quantity", "submit"];

  connect() {
    this.toggle();
  }

  toggle() {
    const value = parseInt(this.quantityTarget.value || "0", 10);
    const valid = value > 0;

    if (this.hasSubmitTarget) {
      this.submitTarget.disabled = !valid;
    }
  }
}
