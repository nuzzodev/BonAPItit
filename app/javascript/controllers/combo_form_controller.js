// app/javascript/controllers/combo_form_controller.js
import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = [
    "container",
    "template",
    "row",
    "quantity",
    "unitCost",
    "lineSubtotal",
    "destroy",
    "count",
  ];

  connect() {
    this.recalculate();
  }

  // ============ FILAS ============

  addRow(event) {
    event.preventDefault();
    const index = Date.now();
    const html = this.templateTarget.innerHTML.replace(/NEW/g, index);
    this.containerTarget.insertAdjacentHTML("beforeend", html);
    this.recalculate();
  }

  removeRow(event) {
    event.preventDefault();
    const row = event.target.closest(".dish-combo-row");
    if (!row) return;

    const destroyInput = row.querySelector(
      "[data-combo-form-target='destroy']",
    );
    if (destroyInput) {
      destroyInput.value = "1";
      row.classList.add("d-none");
    } else {
      row.remove();
    }

    this.recalculate();
  }

  // ============ RECALCULAR ============

  recalculate() {
    let count = 0;

    this.rowTargets.forEach((row) => {
      if (row.classList.contains("d-none")) return;

      const quantity =
        parseInt(
          row.querySelector("[data-combo-form-target='quantity']")?.value,
        ) || 0;
      if (quantity > 0) count++;
    });

    if (this.hasCountTarget) this.countTarget.textContent = count;
  }
}
