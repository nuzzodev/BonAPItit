// app/javascript/controllers/image_upload_controller.js
import { Controller } from "@hotwired/stimulus";

// Controla el uploader de imágenes: selección, drag & drop y validación
// del máximo de imágenes restantes antes de enviar el formulario.
export default class extends Controller {
  static targets = ["input", "submit", "status"];
  static values = { max: Number };

  connect() {
    this.updateState();
  }

  choose() {
    this.updateState();
  }

  dragover(event) {
    event.preventDefault();
    this.element.classList.add("image-uploader--dragover");
  }

  dragleave(event) {
    event.preventDefault();
    this.element.classList.remove("image-uploader--dragover");
  }

  drop(event) {
    event.preventDefault();
    this.element.classList.remove("image-uploader--dragover");

    const files = event.dataTransfer?.files;
    if (!files || files.length === 0) return;

    try {
      this.inputTarget.files = files;
    } catch (_error) {
      return;
    }

    this.updateState();
  }

  updateState() {
    const files = Array.from(this.inputTarget.files || []);
    const count = files.length;
    const exceedsMax = count > this.maxValue;

    if (this.hasStatusTarget) {
      if (count === 0) {
        this.statusTarget.textContent = "Ningún archivo seleccionado.";
        this.statusTarget.classList.remove("text-danger", "text-success");
      } else if (exceedsMax) {
        this.statusTarget.textContent =
          `Solo puedes agregar ${this.maxValue} imagen(es) más.`;
        this.statusTarget.classList.add("text-danger");
        this.statusTarget.classList.remove("text-success");
      } else {
        const names = files.map((file) => file.name).join(", ");
        this.statusTarget.textContent =
          `${count} imagen(es) lista(s): ${names}`;
        this.statusTarget.classList.add("text-success");
        this.statusTarget.classList.remove("text-danger");
      }
    }

    if (this.hasSubmitTarget) {
      this.submitTarget.disabled = count === 0 || exceedsMax;
    }

    this.element.classList.toggle(
      "image-uploader--ready",
      count > 0 && !exceedsMax,
    );
  }
}
