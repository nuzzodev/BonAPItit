// app/javascript/controllers/ingredient_form_controller.js
import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["shelfLifeWrapper"];

  connect() {
    this.toggle();
  }

  toggle() {
    if (!this.hasShelfLifeWrapperTarget) return;
    const perishableCheckbox = this.element.querySelector(
      "input[name='ingredient[perishable]']",
    );
    if (!perishableCheckbox) return;

    if (perishableCheckbox.checked) {
      this.shelfLifeWrapperTarget.classList.remove("d-none");
    } else {
      this.shelfLifeWrapperTarget.classList.add("d-none");
      const shelfLifeInput = this.shelfLifeWrapperTarget.querySelector("input");
      if (shelfLifeInput) shelfLifeInput.value = "";
    }
  }
}
