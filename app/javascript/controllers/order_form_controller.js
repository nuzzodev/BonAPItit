// app/javascript/controllers/order_form_controller.js
import { Controller } from "@hotwired/stimulus";
import { showToast } from "utils/toast";
import { escapeHtml, escapeAttribute } from "utils/html";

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
    "detailNotesWrapper",
    "summarySubtotal",
    "summaryTax",
    "summaryTotal",
    "count",
    "cardBadge",
    "submitBtn",
  ];
  static values = { taxRate: Number };

  connect() {
    this.recalculate();
    this.syncAllBadges();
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
    const itemImage = card.dataset.itemImage || "";

    const existingRow = this.findRowFor(itemType, itemId);
    let totalQty = 1;

    if (existingRow) {
      const qty = existingRow.querySelector(
        "[data-order-form-target='quantity']",
      );
      if (qty) {
        qty.value = (parseInt(qty.value) || 0) + 1;
        totalQty = parseInt(qty.value) || 1;
      }
    } else {
      this.createRowFor(itemType, itemId, itemName, itemPrice, 1, itemImage);
      totalQty = 1;
    }

    this.recalculate();
    this.syncBadgeFor(itemType, itemId);

    const suffix = totalQty > 1 ? ` (${totalQty} en total)` : "";
    showToast(`${itemName} añadido${suffix}`, "success");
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
    this.syncBadgeFor(itemType, itemId);
    // Sin toast en decremento: el badge comunica el cambio.
  }

  // ============ TOGGLE NOTA POR FILA ============

  toggleDetailNotes(event) {
    event.preventDefault();
    const row = event.target.closest(".order-detail-row");
    if (!row) return;
    const wrapper = row.querySelector(
      "[data-order-form-target='detailNotesWrapper']",
    );
    if (!wrapper) return;

    wrapper.classList.toggle("d-none");
    if (!wrapper.classList.contains("d-none")) {
      const input = wrapper.querySelector("input, textarea");
      if (input) input.focus({ preventScroll: true });
    }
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

  createRowFor(itemType, itemId, itemName, itemPrice, quantity, itemImage = "") {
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
      const safeImage = escapeAttribute(itemImage);
      const safeName = escapeHtml(itemName);
      const thumbnail = itemImage
        ? `<img src="${safeImage}" alt="" class="order-detail-thumb flex-shrink-0">`
        : `<div class="bg-primary bg-opacity-10 text-primary rounded-2 p-2 flex-shrink-0">
      <i class="bi bi-${iconClass} fs-4 item-icon"></i>
    </div>`;

      badge.innerHTML = `
    ${thumbnail}
    <div class="min-w-0 flex-grow-1">
      <div class="fw-bold fs-5 item-name text-truncate">${safeName}</div>
      <div class="text-muted small item-price">${this.formatMoney(itemPrice)}</div>
    </div>
  `;
      badge.dataset.itemPrice = itemPrice;
      badge.dataset.itemId = itemId;
      badge.dataset.itemType = itemType;
    }
  }

  removeRow(event) {
    const row = event.target.closest(".order-detail-row");
    if (!row) return;
    row.remove();
    this.recalculate();
    this.syncAllBadges();
  }

  // ============ BADGES DE CANTIDAD (sincronización) ============

  syncAllBadges() {
    this.cardBadgeTargets.forEach((badge) => {
      const itemId = badge.dataset.cardBadgeItemId;
      const itemType = badge.dataset.cardBadgeItemType;
      if (itemId && itemType) this.syncBadgeFor(itemType, itemId);
    });
  }

  syncBadgeFor(itemType, itemId) {
    const badge = this.cardBadgeTargets.find(
      (b) =>
        b.dataset.cardBadgeItemId === String(itemId) &&
        b.dataset.cardBadgeItemType === itemType,
    );
    if (!badge) return;

    const row = this.findRowFor(itemType, String(itemId));
    const qty = row
      ? parseInt(
          row.querySelector("[data-order-form-target='quantity']")?.value ||
            "0",
        )
      : 0;

    if (qty > 0) {
      badge.textContent = qty;
      badge.classList.remove("d-none");
    } else {
      badge.textContent = "0";
      badge.classList.add("d-none");
    }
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

    // Bloqueo/desbloqueo de botones de submit según haya filas
    if (this.hasSubmitBtnTarget) {
      this.submitBtnTargets.forEach((btn) => {
        btn.disabled = rowCount === 0;
      });
    }

    this.syncAllBadges();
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
