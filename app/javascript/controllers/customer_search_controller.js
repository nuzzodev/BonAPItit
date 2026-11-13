import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = [
    "input",
    "results",
    "hidden",
    "selectedWrapper",
    "selectedName",
    "selectedDoc",
    "inputWrapper",
  ];
  static values = { url: String };

  connect() {
    this.timeout = null;
  }

  search() {
    clearTimeout(this.timeout);
    const q = this.inputTarget.value.trim();

    if (q.length < 2) {
      this.resultsTarget.innerHTML = "";
      return;
    }

    this.timeout = setTimeout(() => {
      const url = this.urlValue || "/customers/search";
      fetch(`${url}?q=${encodeURIComponent(q)}`, {
        headers: { Accept: "application/json" },
      })
        .then((r) => r.json())
        .then((data) => this.renderResults(data))
        .catch(() => {
          this.resultsTarget.innerHTML =
            '<div class="alert alert-danger small mb-0">Error al buscar.</div>';
        });
    }, 300);
  }

  renderResults(customers) {
    if (customers.length === 0) {
      this.resultsTarget.innerHTML =
        '<div class="text-muted small">Sin resultados.</div>';
      return;
    }

    const html = customers
      .map(
        (c) => `
      <button type="button"
              class="list-group-item list-group-item-action d-flex justify-content-between align-items-center"
              data-action="click->customer-search#pick"
              data-customer-id="${c.id}"
              data-customer-name="${this.escape(c.full_name)}"
              data-customer-doc="${this.escape(c.document_number || "")}">
        <div>
          <div class="fw-semibold">${this.escape(c.full_name)}</div>
          <small class="text-muted">${this.escape(c.document_number || "Sin documento")}</small>
        </div>
        <i class="bi bi-check-circle text-primary"></i>
      </button>
    `,
      )
      .join("");

    this.resultsTarget.innerHTML = `<div class="list-group list-group-flush border rounded">${html}</div>`;
  }

  pick(event) {
    const id = event.currentTarget.dataset.customerId;
    const name = event.currentTarget.dataset.customerName;
    const doc = event.currentTarget.dataset.customerDoc;

    // Guardar en hidden
    if (this.hasHiddenTarget) this.hiddenTarget.value = id;

    // Mostrar cliente seleccionado
    if (this.hasSelectedNameTarget) this.selectedNameTarget.textContent = name;
    if (this.hasSelectedDocTarget) this.selectedDocTarget.textContent = doc;

    if (this.hasSelectedWrapperTarget)
      this.selectedWrapperTarget.classList.remove("d-none");
    if (this.hasInputWrapperTarget)
      this.inputWrapperTarget.classList.add("d-none");

    // Limpiar
    if (this.hasInputTarget) this.inputTarget.value = "";
    if (this.hasResultsTarget) this.resultsTarget.innerHTML = "";
  }

  clearSelection(event) {
    if (event) event.preventDefault();

    if (this.hasHiddenTarget) this.hiddenTarget.value = "";
    if (this.hasSelectedNameTarget) this.selectedNameTarget.textContent = "";
    if (this.hasSelectedDocTarget) this.selectedDocTarget.textContent = "";

    if (this.hasSelectedWrapperTarget)
      this.selectedWrapperTarget.classList.add("d-none");
    if (this.hasInputWrapperTarget)
      this.inputWrapperTarget.classList.remove("d-none");

    if (this.hasInputTarget) this.inputTarget.focus();
  }

  // Se llama desde el modal de "Nuevo cliente" al crear el cliente
  selectCustomer(id, name, doc) {
    if (this.hasHiddenTarget) this.hiddenTarget.value = id;
    if (this.hasSelectedNameTarget) this.selectedNameTarget.textContent = name;
    if (this.hasSelectedDocTarget)
      this.selectedDocTarget.textContent = doc || "";
    if (this.hasSelectedWrapperTarget)
      this.selectedWrapperTarget.classList.remove("d-none");
    if (this.hasInputWrapperTarget)
      this.inputWrapperTarget.classList.add("d-none");
  }

  escape(str) {
    const div = document.createElement("div");
    div.textContent = str;
    return div.innerHTML;
  }
}
