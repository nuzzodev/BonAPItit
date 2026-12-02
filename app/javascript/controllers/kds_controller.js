// app/javascript/controllers/kds_controller.js
import { Controller } from "@hotwired/stimulus";
import { createConsumer } from "@rails/actioncable";

// Tablero del KDS en vivo.
//
// El canal solo avisa "refresh": cada cliente vuelve a pedir el tablero con su
// propia sesión, de modo que los botones se renderizan según sus permisos.
// Queda un sondeo lento de respaldo por si el WebSocket se cae.
export default class extends Controller {
  static targets = ["board", "status", "lastUpdate"];
  static values = {
    refreshUrl: String,
    channel: { type: String, default: "KdsChannel" },
    fallbackInterval: { type: Number, default: 30000 },
  };

  connect() {
    if (this.consumer) return;

    this.fetching = false;
    this.refreshQueued = false;
    this.consumer = createConsumer();
    this.subscribe();
    this.startFallbackPolling();
    this.markUpdated();
  }

  disconnect() {
    this.teardown();
  }

  teardown() {
    clearTimeout(this.refreshTimer);
    clearInterval(this.pollTimer);
    this.refreshTimer = null;
    this.pollTimer = null;

    if (this.subscription) {
      this.subscription.unsubscribe();
      this.subscription = null;
    }

    if (this.consumer) {
      this.consumer.disconnect();
      this.consumer = null;
    }
  }

  subscribe() {
    this.subscription = this.consumer.subscriptions.create(
      { channel: this.channelValue },
      {
        connected: () => this.setStatus("live", "En vivo"),
        disconnected: () => this.setStatus("offline", "Reconectando…"),
        received: (data) => {
          if (data && data.event === "refresh") this.requestRefresh();
        },
      },
    );
  }

  startFallbackPolling() {
    clearInterval(this.pollTimer);
    this.pollTimer = setInterval(
      () => this.performRefresh(),
      Math.max(this.fallbackIntervalValue, 5000),
    );
  }

  refreshNow(event) {
    if (event) event.preventDefault();
    this.performRefresh();
  }

  requestRefresh() {
    clearTimeout(this.refreshTimer);
    this.refreshTimer = setTimeout(() => this.performRefresh(), 150);
  }

  async performRefresh() {
    if (this.fetching || !this.element.isConnected) {
      this.refreshQueued = this.fetching;
      return;
    }

    this.fetching = true;
    this.refreshQueued = false;

    try {
      const response = await fetch(this.refreshUrlValue, {
        headers: {
          Accept: "text/html",
          "X-Requested-With": "XMLHttpRequest",
        },
        credentials: "same-origin",
      });
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
      // Si la sesión expiró, Rails redirige al login: no inyectes esa página
      // dentro del tablero.
      if (response.redirected) throw new Error("Sesión expirada");

      this.boardTarget.innerHTML = await response.text();
      this.markUpdated();
    } catch (error) {
      console.error("KDS refresh error:", error);
      this.setStatus("offline", "Sin conexión");
    } finally {
      this.fetching = false;
      if (this.refreshQueued) this.requestRefresh();
    }
  }

  markUpdated() {
    if (!this.hasLastUpdateTarget) return;

    const now = new Date().toLocaleTimeString();
    this.lastUpdateTarget.textContent = `Actualizado: ${now}`;
  }

  setStatus(state, label) {
    if (!this.hasStatusTarget) return;

    this.statusTarget.textContent = label;
    this.statusTarget.classList.remove(
      "text-bg-success",
      "text-bg-warning",
      "text-bg-secondary",
    );
    this.statusTarget.classList.add(
      state === "live" ? "text-bg-success" : "text-bg-warning",
    );
  }
}
