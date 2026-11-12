import "@hotwired/turbo-rails";
import "controllers";
import * as bootstrap from "bootstrap";
document.addEventListener("turbo:load", () => {
  document.querySelectorAll('[data-bs-toggle="tooltip"]').forEach((el) => {
    bootstrap.Tooltip.getOrCreateInstance(el);
  });
});

// Chart.js + Chartkick
import Chart from "chart.js/auto";
import "chartkick";

// Chartkick busca window.Chart global
window.Chart = Chart;
