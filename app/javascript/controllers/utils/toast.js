// app/javascript/controllers/utils/toast.js
// Toast casero sin dependencia de window.bootstrap.Toast
// (Bootstrap 5.3 con importmap + UMD no expone Toast de forma confiable en este proyecto).
// Uso: showToast("Mensaje", "success" | "danger" | "warning" | "info")

export function showToast(message, variant = "success") {
  const container = document.getElementById("toast-container");
  if (!container) return;

  const el = document.createElement("div");
  el.className = `toast-custom align-items-center text-bg-${variant} border-0 shadow`;
  el.setAttribute("role", "alert");
  el.style.cssText =
    "min-width: 250px; padding: .75rem 1rem; border-radius: .5rem; opacity: 0; transition: opacity .2s ease-in-out, transform .2s ease-in-out; transform: translateY(-10px);";
  el.innerHTML = `<div class="d-flex align-items-center gap-2">
    <span>${escapeHtml(message)}</span>
  </div>`;
  container.appendChild(el);

  requestAnimationFrame(() => {
    el.style.opacity = "1";
    el.style.transform = "translateY(0)";
  });

  setTimeout(() => {
    el.style.opacity = "0";
    el.style.transform = "translateY(-10px)";
    setTimeout(() => el.remove(), 250);
  }, 3000);
}

function escapeHtml(str) {
  const div = document.createElement("div");
  div.textContent = str;
  return div.innerHTML;
}
