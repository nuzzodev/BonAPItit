// app/javascript/controllers/image_gallery_controller.js
import { Controller } from "@hotwired/stimulus";

// Abre el modal de galería en la imagen seleccionada y mantiene el contador.
// El carrusel de Bootstrap aporta el deslizado táctil, flechas e indicadores.
export default class extends Controller {
  static targets = ["modal", "carousel", "counter"];

  connect() {
    this.pendingIndex = 0;
    this.boundShown = this.handleShown.bind(this);
    this.boundSlid = this.handleSlid.bind(this);

    this.modalTarget.addEventListener("shown.bs.modal", this.boundShown);
    this.carouselTarget.addEventListener("slid.bs.carousel", this.boundSlid);
  }

  disconnect() {
    this.modalTarget.removeEventListener("shown.bs.modal", this.boundShown);
    this.carouselTarget.removeEventListener("slid.bs.carousel", this.boundSlid);
  }

  open(event) {
    const index = Number(event.params.index ?? 0);
    this.pendingIndex = Number.isFinite(index) && index >= 0 ? index : 0;
    this.updateCounter(this.pendingIndex);
  }

  handleShown(event) {
    if (event.target !== this.modalTarget) return;
    if (!window.bootstrap?.Carousel) return;

    const carousel = window.bootstrap.Carousel.getOrCreateInstance(
      this.carouselTarget,
      { interval: false },
    );

    carousel.to(this.pendingIndex || 0);
    this.updateCounter(this.pendingIndex || 0);
  }

  handleSlid(event) {
    this.updateCounter(event.to || 0);
  }

  updateCounter(index) {
    if (!this.hasCounterTarget) return;

    const total = this.carouselTarget.querySelectorAll(".carousel-item").length;
    if (total === 0) return;

    this.counterTarget.textContent = `${index + 1} / ${total}`;
  }
}
