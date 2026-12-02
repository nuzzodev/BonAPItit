// app/javascript/controllers/supplier_search_controller.js
import { Controller } from "@hotwired/stimulus";
import { showToast } from "utils/toast";

export default class extends Controller {
  static targets = [
    "input",
    "results",
    "hidden",
    "selectedWrapper",
    "selectedName",
    "selectedRif",
    "inputWrapper",
    "newSupplierModal",
    "newSupplierForm",
    "newSupplierErrors",
    "newSupplierSubmit",
  ];
  static values = { url: String };

  connect() {
    if (this.hasNewSupplierModalTarget) {
      this.boundOnModalShown = this.onModalShown.bind(this);
      this.boundOnModalHidden = this.onModalHidden.bind(this);
      this.newSupplierModalTarget.addEventListener(
        "shown.bs.modal",
        this.boundOnModalShown,
      );
      this.newSupplierModalTarget.addEventListener(
        "hidden.bs.modal",
        this.boundOnModalHidden,
      );
    }
    this.timeout = null;
  }

  disconnect() {
    if (this.hasNewSupplierModalTarget) {
      this.newSupplierModalTarget.removeEventListener(
        "shown.bs.modal",
        this.boundOnModalShown,
      );
      this.newSupplierModalTarget.removeEventListener(
        "hidden.bs.modal",
        this.boundOnModalHidden,
      );
    }
  }

  // ============ BÚSQUEDA ============

  search() {
    clearTimeout(this.timeout);
    const q = this.inputTarget.value.trim();

    if (q.length < 2) {
      this.resultsTarget.innerHTML = "";
      return;
    }

    this.timeout = setTimeout(() => {
      fetch(`${this.urlValue}?q=${encodeURIComponent(q)}`, {
        headers: { Accept: "application/json" },
      })
        .then((r) => r.json())
        .then((suppliers) => this.renderResults(suppliers))
        .catch(() => {
          this.resultsTarget.innerHTML =
            '<div class="text-danger small">Error al buscar.</div>';
        });
    }, 300);
  }

  renderResults(suppliers) {
    if (!suppliers.length) {
      this.resultsTarget.innerHTML =
        '<div class="text-muted small">Sin resultados.</div>';
      return;
    }
    this.resultsTarget.innerHTML = suppliers
      .map(
        (s) => `
      <button type="button"
              class="list-group-item list-group-item-action"
              data-action="click->supplier-search#selectSupplier"
              data-supplier-id="${s.id}"
              data-supplier-name="${this.escape(s.name)}"
              data-supplier-rif="${this.escape(s.rif || "")}">
        <strong>${this.escape(s.name)}</strong>
        <small class="text-muted ms-2">${this.escape(s.rif || "")}</small>
      </button>
    `,
      )
      .join("");
  }

  selectSupplier(event) {
    const btn = event.target.closest("[data-supplier-id]");
    if (!btn) return;

    this.hiddenTarget.value = btn.dataset.supplierId;
    this.selectedNameTarget.textContent = btn.dataset.supplierName;
    this.selectedRifTarget.textContent = btn.dataset.supplierRif;
    this.selectedWrapperTarget.classList.remove("d-none");
    this.inputWrapperTarget.classList.add("d-none");
    this.resultsTarget.innerHTML = "";
    this.inputTarget.value = "";

    // Notifica al form de compra para que recalcule el estado del submit
    this.dispatch("selected", { detail: { id: btn.dataset.supplierId } });
  }

  clearSelection(event) {
    event.preventDefault();
    this.hiddenTarget.value = "";
    this.selectedWrapperTarget.classList.add("d-none");
    this.inputWrapperTarget.classList.remove("d-none");
    this.inputTarget.value = "";
    this.inputTarget.focus();

    this.dispatch("cleared");
  }

  // ============ MODAL NUEVO PROVEEDOR ============

  onModalShown() {
    this.newSupplierFormTarget.querySelectorAll("input").forEach((input) => {
      input.value = "";
    });
    this.hideErrors();

    requestAnimationFrame(() => {
      const first = this.newSupplierFormTarget.querySelector(
        "input[name='supplier[rif]']",
      );
      if (first) first.focus({ preventScroll: true });
    });
  }

  onModalHidden() {
    if (!this.inputWrapperTarget.classList.contains("d-none")) {
      requestAnimationFrame(() => {
        this.inputTarget.focus({ preventScroll: true });
      });
    }
  }

  closeModal() {
    if (!this.hasNewSupplierModalTarget) return;
    const dismissBtn = this.newSupplierModalTarget.querySelector(
      '[data-bs-dismiss="modal"]',
    );
    if (dismissBtn) dismissBtn.click();
  }

  submitNewSupplier(event) {
    event.preventDefault();
    if (!this.hasNewSupplierFormTarget) return;

    const requiredInputs = Array.from(
      this.newSupplierFormTarget.querySelectorAll(
        "input[data-required='true']",
      ),
    );
    const missing = requiredInputs.filter((input) => input.value.trim() === "");
    if (missing.length > 0) {
      requiredInputs.forEach((input) => {
        input.classList.toggle("is-invalid", input.value.trim() === "");
      });
      if (missing[0]) missing[0].focus({ preventScroll: true });
      return;
    }
    requiredInputs.forEach((input) => input.classList.remove("is-invalid"));

    this.hideErrors();
    this.newSupplierSubmitTarget.disabled = true;

    const formData = new FormData();
    this.newSupplierFormTarget
      .querySelectorAll("input[name]")
      .forEach((input) => {
        formData.append(input.name, input.value);
      });

    fetch("/suppliers.json", {
      method: "POST",
      headers: {
        "X-CSRF-Token": this.csrfToken(),
        Accept: "application/json",
      },
      body: formData,
    })
      .then(async (response) => {
        const data = await response.json().catch(() => ({}));
        if (!response.ok) {
          this.showErrors(data.errors || ["Error al crear el proveedor."]);
          return;
        }
        this.onSupplierCreated(data);
      })
      .catch(() => {
        this.showErrors(["Error de red. Intenta de nuevo."]);
      })
      .finally(() => {
        this.newSupplierSubmitTarget.disabled = false;
      });
  }

  onSupplierCreated(supplier) {
    this.hiddenTarget.value = supplier.id;
    this.selectedNameTarget.textContent = supplier.name;
    this.selectedRifTarget.textContent = supplier.rif || "";
    this.selectedWrapperTarget.classList.remove("d-none");
    this.inputWrapperTarget.classList.add("d-none");
    this.resultsTarget.innerHTML = "";
    this.inputTarget.value = "";

    this.closeModal();
    showToast("Proveedor creado correctamente.", "success");

    this.dispatch("selected", { detail: { id: supplier.id } });
  }

  // ============ HELPERS ============

  showErrors(errors) {
    this.newSupplierErrorsTarget.innerHTML = `
      <strong><i class="bi bi-exclamation-triangle me-1"></i>Revisa los errores:</strong>
      <ul class="mb-0 mt-1">${errors.map((e) => `<li>${this.escape(e)}</li>`).join("")}</ul>
    `;
    this.newSupplierErrorsTarget.classList.remove("d-none");
  }

  hideErrors() {
    this.newSupplierErrorsTarget.classList.add("d-none");
    this.newSupplierErrorsTarget.innerHTML = "";
  }

  csrfToken() {
    const meta = document.querySelector('meta[name="csrf-token"]');
    return meta ? meta.content : "";
  }

  escape(str) {
    const div = document.createElement("div");
    div.textContent = str;
    return div.innerHTML;
  }
}
