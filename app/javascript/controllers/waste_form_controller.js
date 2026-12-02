// app/javascript/controllers/waste_form_controller.js
import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = [
    "itemType",
    "ingredientWrapper",
    "dishWrapper",
    "ingredientSelect",
    "dishSelect",
    "measureSelect",
    "quantity",
    "unitCostDisplay",
    "summaryItem",
    "summaryQuantity",
    "summaryUnitCost",
    "summaryValue",
    "submitBtn",
  ];

  connect() {
    this.toggleItemType();
    this.recalculate();
  }

  // ============ TOGGLE INGREDIENTE / DISH ============

  toggleItemType() {
    const selected = this.itemTypeTargets.find((r) => r.checked);
    if (!selected) return;

    if (selected.value === "ingredient") {
      this.ingredientWrapperTarget.classList.remove("d-none");
      this.dishWrapperTarget.classList.add("d-none");
      if (this.hasDishSelectTarget) this.dishSelectTarget.value = "";
    } else {
      this.ingredientWrapperTarget.classList.add("d-none");
      this.dishWrapperTarget.classList.remove("d-none");
      if (this.hasIngredientSelectTarget)
        this.ingredientSelectTarget.value = "";
    }

    this.onItemChange();
  }

  // ============ AL CAMBIAR INGREDIENTE ============

  onIngredientChange() {
    if (!this.hasIngredientSelectTarget) return;
    const option = this.ingredientSelectTarget.selectedOptions[0];
    if (!option || !option.value) {
      this.onItemChange();
      return;
    }

    // Auto-completar medida con base_measure
    const baseMeasureId = option.dataset.baseMeasureId;
    if (baseMeasureId && this.hasMeasureSelectTarget) {
      this.measureSelectTarget.value = baseMeasureId;
    }

    this.onItemChange();
  }

  // ============ AL CAMBIAR DISH ============

  onDishChange() {
    if (!this.hasDishSelectTarget) return;
    const option = this.dishSelectTarget.selectedOptions[0];
    if (!option || !option.value) {
      this.onItemChange();
      return;
    }

    // Dish resale: medida debe ser "unit"
    if (this.hasMeasureSelectTarget) {
      const unitOption = Array.from(this.measureSelectTarget.options).find(
        (o) => o.dataset.type === "unit",
      );
      if (unitOption) this.measureSelectTarget.value = unitOption.value;
    }

    this.onItemChange();
  }

  // ============ CAMBIO GENERAL DE ÍTEM ============

  onItemChange() {
    const itemName = this.currentItemName();
    const unitCost = this.currentUnitCost();

    if (this.hasSummaryItemTarget) {
      this.summaryItemTarget.textContent = itemName || "—";
    }

    if (this.hasUnitCostDisplayTarget) {
      this.unitCostDisplayTarget.value =
        unitCost != null ? this.formatMoney(unitCost) : "—";
    }

    if (this.hasSummaryUnitCostTarget) {
      this.summaryUnitCostTarget.textContent =
        unitCost != null ? this.formatMoney(unitCost) : "—";
    }

    this.recalculate();
  }

  // ============ RECALCULAR ============

  recalculate() {
    const quantity = parseFloat(this.quantityTarget?.value) || 0;
    const unitCost = this.currentUnitCost() || 0;
    const factor = this.currentMeasureFactor();
    const baseFactor = this.currentItemBaseFactor();

    const baseQuantity =
      baseFactor > 0 ? quantity * (factor / baseFactor) : quantity;
    const value = baseQuantity * unitCost;

    if (this.hasSummaryQuantityTarget) {
      const measureLabel = this.currentMeasureLabel();
      this.summaryQuantityTarget.textContent =
        quantity > 0 ? `${quantity.toFixed(3)} ${measureLabel}`.trim() : "—";
    }

    if (this.hasSummaryValueTarget) {
      this.summaryValueTarget.textContent = this.formatMoney(value);
    }

    this.updateSubmitState();
  }

  // ============ HELPERS ============

  currentItemType() {
    const selected = this.itemTypeTargets.find((r) => r.checked);
    return selected ? selected.value : null;
  }

  currentItemName() {
    const type = this.currentItemType();
    if (type === "ingredient") {
      const opt = this.ingredientSelectTarget?.selectedOptions[0];
      return opt && opt.value ? opt.text : null;
    } else if (type === "dish") {
      const opt = this.dishSelectTarget?.selectedOptions[0];
      return opt && opt.value ? opt.text : null;
    }
    return null;
  }

  currentUnitCost() {
    const type = this.currentItemType();
    if (type === "ingredient") {
      const opt = this.ingredientSelectTarget?.selectedOptions[0];
      if (!opt || !opt.value) return null;
      return parseFloat(opt.dataset.unitCost || "0");
    } else if (type === "dish") {
      const opt = this.dishSelectTarget?.selectedOptions[0];
      if (!opt || !opt.value) return null;
      return parseFloat(opt.dataset.unitCost || "0");
    }
    return null;
  }

  currentMeasureFactor() {
    const opt = this.measureSelectTarget?.selectedOptions[0];
    return opt ? parseFloat(opt.dataset.factor || "1") : 1;
  }

  currentItemBaseFactor() {
    const type = this.currentItemType();
    if (type === "ingredient") {
      const opt = this.ingredientSelectTarget?.selectedOptions[0];
      if (!opt) return 1;
      return parseFloat(opt.dataset.baseFactor || "1");
    }
    return 1;
  }

  currentMeasureLabel() {
    const opt = this.measureSelectTarget?.selectedOptions[0];
    if (!opt) return "";
    const match = opt.text.match(/\(([^)]+)\)/);
    return match ? match[1] : "";
  }

  // ============ SUBMIT BLOQUEADO ============

  updateSubmitState() {
    if (!this.hasSubmitBtnTarget) return;

    const type = this.currentItemType();
    const hasItem = this.currentItemName() != null;
    const hasMeasure = this.measureSelectTarget?.value;
    const quantity = parseFloat(this.quantityTarget?.value) || 0;
    const unitCost = this.currentUnitCost();
    const hasUnitCost = unitCost != null && unitCost >= 0;

    // reason / type de merma / fecha (aunque el backend los valide, la UX
    // solo libera el submit con el form completo).
    const reason = this.element
      .querySelector("input[name='waste[reason]']")
      ?.value?.trim();
    const wasteType = this.element.querySelector(
      "select[name='waste[type]']",
    )?.value;
    const date = this.element.querySelector("input[name='waste[date]']")?.value;

    const ready =
      type != null &&
      hasItem &&
      hasMeasure &&
      quantity > 0 &&
      hasUnitCost &&
      reason &&
      wasteType &&
      date;

    this.submitBtnTargets.forEach((btn) => {
      btn.disabled = !ready;
    });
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
