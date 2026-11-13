import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = [
    "container",
    "row",
    "type",
    "amount",
    "tip",
    "summarySubtotal",
    "summaryTax",
    "summaryTip",
    "summaryTotal",
    "sumAmounts",
    "diff",
    "diffLabel",
    "alertBox",
    "submitBtn",
    "count",
  ];
  static values = {
    subtotal: Number,
    taxRate: Number,
    tip: Number,
  };

  connect() {
    this.recalculate();
  }

  addDetail() {
    const template = document.getElementById("payment_detail_template");
    const index = Date.now();
    const html = template.innerHTML.replace(/NEW/g, index);
    this.containerTarget.insertAdjacentHTML("beforeend", html);
    this.recalculate();
  }

  removeDetail(event) {
    const row = event.target.closest(".payment-detail-row");
    if (this.rowTargets.length <= 1) {
      this.showAlert("Debe haber al menos un método de pago.", "warning");
      return;
    }
    row.remove();
    this.recalculate();
  }

  recalculate() {
    const tip = parseFloat(this.tipTarget.value) || 0;
    const subtotal = this.subtotalValue;
    const tax = Math.round(subtotal * this.taxRateValue * 100) / 100;
    const total = Math.round((subtotal + tax + tip) * 100) / 100;

    const amounts = this.amountTargets
      .map((input) => parseFloat(input.value) || 0)
      .reduce((sum, n) => sum + n, 0);

    // Actualizar resumen
    this.summarySubtotalTarget.textContent = this.formatMoney(subtotal);
    this.summaryTaxTarget.textContent = this.formatMoney(tax);
    this.summaryTipTarget.textContent = this.formatMoney(tip);
    this.summaryTotalTarget.textContent = this.formatMoney(total);
    this.sumAmountsTarget.textContent = this.formatMoney(amounts);

    // Calcular diferencia
    const diff = Math.round((total - amounts) * 100) / 100;
    this.diffTarget.textContent = this.formatMoney(Math.abs(diff));

    // Estado
    this.alertBoxTarget.innerHTML = "";

    // Validar duplicados
    const types = this.typeTargets.map((t) => t.value).filter((v) => v !== "");
    const duplicates = types.filter((t, i) => types.indexOf(t) !== i);
    if (duplicates.length > 0) {
      this.diffLabelTarget.textContent = "Error";
      this.diffTarget.className = "col-5 text-end fw-semibold text-danger";
      this.showAlert("Hay métodos de pago duplicados.", "danger");
      this.submitBtnTarget.disabled = true;
      return;
    }

    if (Math.abs(diff) < 0.01) {
      this.diffLabelTarget.textContent = "✓ OK";
      this.diffTarget.className = "col-5 text-end fw-semibold text-success";
      this.showAlert("Los montos coinciden con el total.", "success");
      this.submitBtnTarget.disabled = false;
    } else if (diff > 0) {
      this.diffLabelTarget.textContent = "Faltante";
      this.diffTarget.className = "col-5 text-end fw-semibold text-warning";
      this.showAlert(
        `Faltan ${this.formatMoney(diff)} para completar el total.`,
        "warning",
      );
      this.submitBtnTarget.disabled = true;
    } else {
      this.diffLabelTarget.textContent = "Sobrante";
      this.diffTarget.className = "col-5 text-end fw-semibold text-danger";
      this.showAlert(
        `Hay un sobrante de ${this.formatMoney(Math.abs(diff))}.`,
        "danger",
      );
      this.submitBtnTarget.disabled = true;
    }
  }

  showAlert(message, type) {
    const icons = {
      success: "check-circle",
      warning: "exclamation-triangle",
      danger: "x-octagon",
    };
    this.alertBoxTarget.innerHTML = `
      <div class="alert alert-${type} py-2 mb-0 small">
        <i class="bi bi-${icons[type] || "info-circle"} me-1"></i>${message}
      </div>
    `;
  }

  formatMoney(value) {
    return (
      new Intl.NumberFormat("es-VE", {
        minimumFractionDigits: 2,
        maximumFractionDigits: 2,
      }).format(value) + " Bs."
    );
  }
}
