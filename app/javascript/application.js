import "@hotwired/turbo-rails";
import "controllers";
import * as bootstrap from "bootstrap";

// Bootstrap completo disponible globalmente (Modal, Tab, Tooltip, etc.)
window.bootstrap = bootstrap;

// Chartkick
import Chart from "chart.js/auto";
import "chartkick";
window.Chart = Chart;

// Init tooltips
document.addEventListener("turbo:load", () => {
  document.querySelectorAll('[data-bs-toggle="tooltip"]').forEach((el) => {
    bootstrap.Tooltip.getOrCreateInstance(el);
  });
});
