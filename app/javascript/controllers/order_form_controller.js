import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = [
    "container",
    "template",
    "row",
    "dishHidden",
    "comboHidden",
    "quantity",
    "stockHint",
    "itemBadge",
    "summarySubtotal",
    "summaryTax",
    "summaryTotal",
    "count",
  ];
  static values = { taxRate: Number };

  connect() {
    this.recalculate();
  }

  // ============ ACCIONES DESDE LAS CARDS (+ / −) ============

  incrementFromCard(event) {
    event.preventDefault();
    const card = event.target.closest(".dish-picker-card");
    if (!card) return;
    if (card.classList.contains("opacity-50")) return;

    const itemId = card.dataset.itemId;
    const itemType = card.dataset.itemType;
    const itemName = card.dataset.itemName;
    const itemPrice = parseFloat(card.dataset.itemPrice || "0");

    const existingRow = this.findRowFor(itemType, itemId);

    if (existingRow) {
      const qty = existingRow.querySelector(
        "[data-order-form-target='quantity']",
      );
      if (qty) {
        qty.value = (parseInt(qty.value) || 0) + 1;
      }
    } else {
      this.createRowFor(itemType, itemId, itemName, itemPrice, 1);
    }

    this.recalculate();
  }

  decrementFromCard(event) {
    event.preventDefault();
    const card = event.target.closest(".dish-picker-card");
    if (!card) return;

    const itemId = card.dataset.itemId;
    const itemType = card.dataset.itemType;

    const existingRow = this.findRowFor(itemType, itemId);
    if (!existingRow) return;

    const qty = existingRow.querySelector(
      "[data-order-form-target='quantity']",
    );
    const current = parseInt(qty?.value || "0");

    if (current <= 1) {
      existingRow.remove();
    } else {
      qty.value = current - 1;
    }

    this.recalculate();
  }

  // ============ FILAS ============

  findRowFor(itemType, itemId) {
    return this.rowTargets.find((r) => {
      if (itemType === "combo") {
        const c = r.querySelector("[data-order-form-target='comboHidden']");
        return c && c.value === itemId;
      } else {
        const d = r.querySelector("[data-order-form-target='dishHidden']");
        return d && d.value === itemId;
      }
    });
  }

  createRowFor(itemType, itemId, itemName, itemPrice, quantity) {
    const index = Date.now();
    const html = this.templateTarget.innerHTML.replace(/NEW/g, index);
    this.containerTarget.insertAdjacentHTML("beforeend", html);

    const row = this.rowTargets[this.rowTargets.length - 1];

    const dishHidden = row.querySelector(
      "[data-order-form-target='dishHidden']",
    );
    const comboHidden = row.querySelector(
      "[data-order-form-target='comboHidden']",
    );
    const quantityInput = row.querySelector(
      "[data-order-form-target='quantity']",
    );
    const badge = row.querySelector("[data-order-form-target='itemBadge']");

    if (itemType === "combo") {
      if (comboHidden) comboHidden.value = itemId;
      if (dishHidden) dishHidden.value = "";
    } else {
      if (dishHidden) dishHidden.value = itemId;
      if (comboHidden) comboHidden.value = "";
    }

    if (quantityInput) quantityInput.value = quantity;

    if (badge) {
      const iconClass =
        itemType === "combo"
          ? "boxes"
          : itemType === "resale"
            ? "box-seam"
            : "egg-fried";
      badge.innerHTML = `
    <div class="bg-primary bg-opacity-10 text-primary rounded-2 p-2 flex-shrink-0">
      <i class="bi bi-${iconClass} fs-4 item-icon"></i>
    </div>
    <div class="min-w-0 flex-grow-1">
      <div class="fw-bold fs-5 item-name text-truncate">${itemName}</div>
      <div class="text-muted small item-price">${this.formatMoney(itemPrice)}</div>
    </div>
  `;
      badge.dataset.itemPrice = itemPrice;
    }
  }

  removeRow(event) {
    const row = event.target.closest(".order-detail-row");
    if (!row) return;
    row.remove();
    this.recalculate();
  }

  // ============ RECALCULAR ============

  recalculate() {
    let subtotal = 0;
    let rowCount = 0;

    this.rowTargets.forEach((row) => {
      const badge = row.querySelector("[data-order-form-target='itemBadge']");
      const quantity = parseInt(
        row.querySelector("[data-order-form-target='quantity']")?.value || "0",
      );
      if (!badge || !badge.dataset.itemPrice) return;

      const price = parseFloat(badge.dataset.itemPrice || "0");
      subtotal += price * quantity;
      rowCount++;
    });

    const tax = subtotal * this.taxRateValue;
    const total = subtotal + tax;

    if (this.hasSummarySubtotalTarget)
      this.summarySubtotalTarget.textContent = this.formatMoney(subtotal);
    if (this.hasSummaryTaxTarget)
      this.summaryTaxTarget.textContent = this.formatMoney(tax);
    if (this.hasSummaryTotalTarget)
      this.summaryTotalTarget.textContent = this.formatMoney(total);
    if (this.hasCountTarget) this.countTarget.textContent = rowCount;
  }

  formatMoney(v) {
    return (
      new Intl.NumberFormat("es-VE", {
        minimumFractionDigits: 2,
        maximumFractionDigits: 2,
      }).format(v) + " Bs."
    );
  }
}
