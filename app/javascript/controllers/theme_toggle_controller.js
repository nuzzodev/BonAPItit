// app/javascript/controllers/theme_toggle_controller.js
import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["icon"];

  connect() {
    this.applyTheme(this.currentTheme());
  }

  toggle() {
    const next = this.currentTheme() === "dark" ? "light" : "dark";
    this.applyTheme(next);
    localStorage.setItem("bs-theme", next);
  }

  currentTheme() {
    const attr = document.documentElement.getAttribute("data-bs-theme");
    if (attr === "dark" || attr === "light") return attr;
    return window.matchMedia("(prefers-color-scheme: dark)").matches
      ? "dark"
      : "light";
  }

  applyTheme(theme) {
    document.documentElement.setAttribute("data-bs-theme", theme);
    if (this.hasIconTarget) {
      this.iconTarget.className =
        theme === "dark" ? "bi bi-sun" : "bi bi-moon-stars";
    }
  }
}
