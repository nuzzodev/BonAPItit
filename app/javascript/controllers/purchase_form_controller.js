// app/javascript/controllers/purchase_form_controller.js
import { Controller } from "@hotwired/stimulus";
import { showToast } from "utils/toast";

export default class extends Controller {
  static targets = [
    "container",
    "template",
    "row",
    "ingredientHidden",
    "dishHidden",
    "measureSelect",
    "quantity",
    "unitCost",
    "lineSubtotal",
    "itemBadge",
    "stockHint",
    "count",
    "summarySubtotal",
    "summaryTax",
    "summaryTotal",
    "taxInput",
    "submitBtn",
    "notesWrapper",
    "paymentTypeSelect",
    "invoiceNumberInput",
  ];
  static values = { taxRate: Number };

  connect() {
    this.taxManuallyEdited = false;
    this.recalculate();
  }

  // ============ AGREGAR DESDE EL MODAL ============

  addFromCard(event) {
    event.preventDefault();
    const card = event.target.closest(".purchase-item-card");
    if (!card) return;

    const itemId = card.dataset.itemId;
    const itemType = card.dataset.itemType;
    const itemName = card.dataset.itemName;
    const referencePrice = parseFloat(card.dataset.itemReferencePrice || "0");
    const baseMeasureId = card.dataset.itemBaseMeasureId;

    this.createRowFor(
      itemType,
      itemId,
      itemName,
      referencePrice,
      baseMeasureId,
    );
    this.recalculate();

    showToast(`${itemName} agregado a la compra`, "success");
  }

  // ============ FILAS ============

  createRowFor(itemType, itemId, itemName, referencePrice, baseMeasureId) {
    const index = Date.now();
    const html = this.templateTarget.innerHTML.replace(/NEW/g, index);
    this.containerTarget.insertAdjacentHTML("beforeend", html);

    const row = this.rowTargets[this.rowTargets.length - 1];

    const ingredientHidden = row.querySelector(
      "[data-purchase-form-target='ingredientHidden']",
    );
    const dishHidden = row.querySelector(
      "[data-purchase-form-target='dishHidden']",
    );
    const measureSelect = row.querySelector(
      "[data-purchase-form-target='measureSelect']",
    );
    const unitCost = row.querySelector(
      "[data-purchase-form-target='unitCost']",
    );
    const badge = row.querySelector("[data-purchase-form-target='itemBadge']");

    if (itemType === "resale") {
      if (dishHidden) dishHidden.value = itemId;
      if (ingredientHidden) ingredientHidden.value = "";
    } else {
      if (ingredientHidden) ingredientHidden.value = itemId;
      if (dishHidden) dishHidden.value = "";
    }

    if (measureSelect && baseMeasureId) {
      measureSelect.value = baseMeasureId;
    }

    if (unitCost && referencePrice > 0) {
      unitCost.value = referencePrice.toFixed(4);
    }

    if (badge) {
      const iconClass = itemType === "resale" ? "box-seam" : "egg";
      const badgeClass =
        itemType === "resale" ? "bg-info" : "bg-warning text-dark";
      const badgeLabel = itemType === "resale" ? "Reventa" : "Ingrediente";
      badge.innerHTML = `
        <div class="bg-primary bg-opacity-10 text-primary rounded-2 p-2 flex-shrink-0">
          <i class="bi bi-${iconClass} fs-4 item-icon"></i>
        </div>
        <div class="min-w-0 flex-grow-1">
          <div class="d-flex align-items-center gap-1 mb-1">
            <span class="badge ${badgeClass}">${badgeLabel}</span>
          </div>
          <div class="fw-bold fs-6 item-name text-truncate">${itemName}</div>
        </div>
      `;
    }
  }

  removeRow(event) {
    const row = event.target.closest(".purchase-detail-row");
    if (!row) return;
    row.remove();
    this.recalculate();
  }

  // ============ NOTAS ============

  toggleNotes(event) {
    if (!this.hasNotesWrapperTarget) return;
    if (event.target.checked) {
      this.notesWrapperTarget.classList.remove("d-none");
      const ta = this.notesWrapperTarget.querySelector("textarea");
      if (ta) ta.focus({ preventScroll: true });
    } else {
      this.notesWrapperTarget.classList.add("d-none");
    }
  }

  // ============ TAX MANUAL ============

  onTaxInput() {
    this.taxManuallyEdited = true;
    this.recalculate();
  }

  // ============ SUPPLIER SELECTED/CLEARED (desde supplier-search) ============

  onSupplierSelected() {
    this.recalculate();
  }

  onSupplierCleared() {
    this.recalculate();
  }

  // ============ RECALCULAR ============

  recalculate() {
    let subtotal = 0;
    let validRows = 0;

    this.rowTargets.forEach((row) => {
      const ingredientId = row.querySelector(
        "[data-purchase-form-target='ingredientHidden']",
      )?.value;
      const dishId = row.querySelector(
        "[data-purchase-form-target='dishHidden']",
      )?.value;
      const measureId = row.querySelector(
        "[data-purchase-form-target='measureSelect']",
      )?.value;
      const quantity =
        parseFloat(
          row.querySelector("[data-purchase-form-target='quantity']")?.value,
        ) || 0;
      const unitCost =
        parseFloat(
          row.querySelector("[data-purchase-form-target='unitCost']")?.value,
        ) || 0;

      const lineTotal = quantity * unitCost;
      const lineSubtotalEl = row.querySelector(
        "[data-purchase-form-target='lineSubtotal']",
      );
      if (lineSubtotalEl) {
        lineSubtotalEl.textContent = this.formatMoney(lineTotal);
      }

      const hasItem = ingredientId || dishId;
      if (hasItem && measureId && quantity > 0 && unitCost > 0) {
        subtotal += lineTotal;
        validRows++;
      }
    });

    if (!this.taxManuallyEdited && this.hasTaxInputTarget) {
      const autoTax = subtotal * (this.taxRateValue / 100);
      this.taxInputTarget.value = autoTax.toFixed(2);
    }
    const taxAmount = parseFloat(this.taxInputTarget?.value) || 0;
    const total = subtotal + taxAmount;

    if (this.hasSummarySubtotalTarget)
      this.summarySubtotalTarget.textContent = this.formatMoney(subtotal);
    if (this.hasSummaryTaxTarget)
      this.summaryTaxTarget.textContent = this.formatMoney(taxAmount);
    if (this.hasSummaryTotalTarget)
      this.summaryTotalTarget.textContent = this.formatMoney(total);
    if (this.hasCountTarget) this.countTarget.textContent = validRows;

    this.updateSubmitState(validRows);
  }

  // ============ SUBMIT BLOQUEADO ============

  updateSubmitState(validRows) {
    if (!this.hasSubmitBtnTarget) return;

    // supplier hidden es target de supplier-search, no de purchase-form.
    // Lo leemos por selector dentro del scope del controller.
    const supplierId = this.element
      .querySelector('[data-supplier-search-target="hidden"]')
      ?.value?.trim();

    const paymentTypeId = this.paymentTypeSelectTarget?.value?.trim();
    const invoiceNumber = this.invoiceNumberInputTarget?.value?.trim();

    const ready = validRows > 0 && supplierId && paymentTypeId && invoiceNumber;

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
