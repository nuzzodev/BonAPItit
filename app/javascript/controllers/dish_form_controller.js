// app/javascript/controllers/dish_form_controller.js
import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = [
    "container",
    "template",
    "row",
    "typeSelect",
    "stockWrapper",
    "recipeWrapper",
    "count",
    "ingredientSelect",
    "measureSelect",
    "quantity",
    "yieldPct",
    "lineCost",
    "destroy",
  ];

  connect() {
    this.toggleType();
    this.recalculate();
  }

  // ============ TYPE TOGGLE ============

  toggleType() {
    if (!this.hasTypeSelectTarget) return;
    const type = this.typeSelectTarget.value;

    if (this.hasStockWrapperTarget) {
      this.stockWrapperTarget.classList.toggle("d-none", type !== "resale");
    }
    if (this.hasRecipeWrapperTarget) {
      this.recipeWrapperTarget.classList.toggle("d-none", type !== "recipe");
    }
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
    const row = event.target.closest(".dish-ingredient-row");
    if (!row) return;

    // Si es una fila existente (tiene id), marcarla para destruir.
    const destroyInput = row.querySelector("[data-dish-form-target='destroy']");
    if (destroyInput) {
      destroyInput.value = "1";
      row.classList.add("d-none");
    } else {
      // Si es una fila nueva, quitarla del DOM.
      row.remove();
    }

    this.recalculate();
  }

  // ============ RECALCULAR ============

  recalculate() {
    let totalCost = 0;
    let count = 0;

    this.rowTargets.forEach((row) => {
      if (row.classList.contains("d-none")) return;

      const qty =
        parseFloat(
          row.querySelector("[data-dish-form-target='quantity']")?.value,
        ) || 0;
      const yieldPct =
        parseFloat(
          row.querySelector("[data-dish-form-target='yieldPct']")?.value,
        ) || 100;

      // Costo de línea: no podemos calcularlo exactamente en el cliente
      // (depende de current_base_price del ingrediente y de los factores de medida).
      // Mostramos un placeholder basado en cantidad * yield, que el backend recalculará.
      const costEl = row.querySelector("[data-dish-form-target='lineCost']");
      if (costEl) {
        costEl.textContent =
          qty > 0 ? `~ ${this.formatMoney(0)}` : this.formatMoney(0);
      }

      if (qty > 0) count++;
    });

    if (this.hasCountTarget) this.countTarget.textContent = count;
  }

  formatMoney(v) {
    return (
      "$ " +
      new Intl.NumberFormat("es-VE", {
        minimumFractionDigits: 2,
        maximumFractionDigits: 2,
      }).format(v)
    );
  }
}
