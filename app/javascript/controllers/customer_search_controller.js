// app/javascript/controllers/customer_search_controller.js
import { Controller } from "@hotwired/stimulus";
import { showToast } from "utils/toast";

export default class extends Controller {
  static targets = [
    "input",
    "results",
    "hidden",
    "selectedWrapper",
    "selectedName",
    "selectedDoc",
    "inputWrapper",
    "newCustomerModal",
    "newCustomerForm",
    "newCustomerErrors",
    "newCustomerSubmit",
  ];
  static values = { url: String };

  connect() {
    if (this.hasNewCustomerModalTarget) {
      this.boundOnModalShown = this.onModalShown.bind(this);
      this.boundOnModalHidden = this.onModalHidden.bind(this);
      this.newCustomerModalTarget.addEventListener(
        "shown.bs.modal",
        this.boundOnModalShown,
      );
      this.newCustomerModalTarget.addEventListener(
        "hidden.bs.modal",
        this.boundOnModalHidden,
      );
    }
    this.timeout = null;
  }

  disconnect() {
    if (this.hasNewCustomerModalTarget) {
      this.newCustomerModalTarget.removeEventListener(
        "shown.bs.modal",
        this.boundOnModalShown,
      );
      this.newCustomerModalTarget.removeEventListener(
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
        .then((customers) => this.renderResults(customers))
        .catch(() => {
          this.resultsTarget.innerHTML =
            '<div class="text-danger small">Error al buscar.</div>';
        });
    }, 300);
  }

  renderResults(customers) {
    if (!customers.length) {
      this.resultsTarget.innerHTML =
        '<div class="text-muted small">Sin resultados.</div>';
      return;
    }
    this.resultsTarget.innerHTML = customers
      .map(
        (c) => `
      <button type="button"
              class="list-group-item list-group-item-action"
              data-action="click->customer-search#selectCustomer"
              data-customer-id="${c.id}"
              data-customer-name="${this.escape(c.full_name)}"
              data-customer-doc="${this.escape(c.document_number || "")}">
        <strong>${this.escape(c.full_name)}</strong>
        <small class="text-muted ms-2">${this.escape(c.document_number || "")}</small>
      </button>
    `,
      )
      .join("");
  }

  selectCustomer(event) {
    const btn = event.target.closest("[data-customer-id]");
    if (!btn) return;

    this.hiddenTarget.value = btn.dataset.customerId;
    this.selectedNameTarget.textContent = btn.dataset.customerName;
    this.selectedDocTarget.textContent = btn.dataset.customerDoc;
    this.selectedWrapperTarget.classList.remove("d-none");
    this.inputWrapperTarget.classList.add("d-none");
    this.resultsTarget.innerHTML = "";
    this.inputTarget.value = "";
  }

  clearSelection(event) {
    event.preventDefault();
    this.hiddenTarget.value = "";
    this.selectedWrapperTarget.classList.add("d-none");
    this.inputWrapperTarget.classList.remove("d-none");
    this.inputTarget.value = "";
    this.inputTarget.focus();
  }

  // ============ MODAL NUEVO CLIENTE ============

  onModalShown() {
    this.newCustomerFormTarget.querySelectorAll("input").forEach((input) => {
      input.value = "";
    });
    this.hideErrors();

    requestAnimationFrame(() => {
      const first = this.newCustomerFormTarget.querySelector(
        "input[name='customer[document_number]']",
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
    if (!this.hasNewCustomerModalTarget) return;
    const dismissBtn = this.newCustomerModalTarget.querySelector(
      '[data-bs-dismiss="modal"]',
    );
    if (dismissBtn) dismissBtn.click();
  }

  submitNewCustomer(event) {
    event.preventDefault();
    if (!this.hasNewCustomerFormTarget) return;

    const requiredInputs = Array.from(
      this.newCustomerFormTarget.querySelectorAll(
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
    this.newCustomerSubmitTarget.disabled = true;

    const formData = new FormData();
    this.newCustomerFormTarget
      .querySelectorAll("input[name]")
      .forEach((input) => {
        formData.append(input.name, input.value);
      });

    fetch("/customers.json", {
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
          this.showErrors(data.errors || ["Error al crear el cliente."]);
          return;
        }
        this.onCustomerCreated(data);
      })
      .catch(() => {
        this.showErrors(["Error de red. Intenta de nuevo."]);
      })
      .finally(() => {
        this.newCustomerSubmitTarget.disabled = false;
      });
  }

  onCustomerCreated(customer) {
    this.hiddenTarget.value = customer.id;
    this.selectedNameTarget.textContent = customer.full_name;
    this.selectedDocTarget.textContent = customer.document_number || "";
    this.selectedWrapperTarget.classList.remove("d-none");
    this.inputWrapperTarget.classList.add("d-none");
    this.resultsTarget.innerHTML = "";
    this.inputTarget.value = "";

    this.closeModal();
    showToast("Cliente creado correctamente.", "success");
  }

  // ============ NOTA DE LA ORDEN (TOGGLE) ============

  toggleOrderNotes(event) {
    const wrapper = document.getElementById("order_notes_wrapper");
    if (!wrapper) return;
    if (event.target.checked) {
      wrapper.classList.remove("d-none");
      const ta = wrapper.querySelector("textarea");
      if (ta) ta.focus({ preventScroll: true });
    } else {
      wrapper.classList.add("d-none");
    }
  }

  // ============ HELPERS ============

  showErrors(errors) {
    this.newCustomerErrorsTarget.innerHTML = `
      <strong><i class="bi bi-exclamation-triangle me-1"></i>Revisa los errores:</strong>
      <ul class="mb-0 mt-1">${errors.map((e) => `<li>${this.escape(e)}</li>`).join("")}</ul>
    `;
    this.newCustomerErrorsTarget.classList.remove("d-none");
  }

  hideErrors() {
    this.newCustomerErrorsTarget.classList.add("d-none");
    this.newCustomerErrorsTarget.innerHTML = "";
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
