(function () {
  let dragged = null;

  document.addEventListener("click", function (event) {
    const current = event.target.closest(".variable-scroll");
    document.querySelectorAll(".variable-scroll.expanded").forEach(function (node) {
      if (node !== current) node.classList.remove("expanded");
    });
    if (current) current.classList.add("expanded");
  }, true);

  function saveOrder(container) {
    if (!container) return;
    const values = Array.from(container.querySelectorAll(":scope > .order-chip"))
      .map(function (chip, index) {
        const number = index < 20 ? String.fromCodePoint(0x2460 + index) : String(index + 1) + ".";
        chip.textContent = number + chip.dataset.orderValue;
        return chip.dataset.orderValue;
      });
    if (!window.dash_clientside || !window.dash_clientside.set_props) return;
    window.dash_clientside.set_props("group-order-values", {
      data: { variable: container.dataset.variable, values: values }
    });
  }

  document.addEventListener("dragstart", function (event) {
    dragged = event.target.closest(".order-chip");
    if (!dragged) return;
    dragged.classList.add("dragging");
    event.dataTransfer.effectAllowed = "move";
    event.dataTransfer.setData("text/plain", dragged.dataset.orderValue || "");
  });

  document.addEventListener("dragover", function (event) {
    const container = event.target.closest(".order-chip-container");
    if (!dragged || !container || dragged.parentElement !== container) return;
    event.preventDefault();
    const target = event.target.closest(".order-chip");
    if (!target) {
      container.appendChild(dragged);
      return;
    }
    if (target === dragged || target.parentElement !== container) return;
    const rect = target.getBoundingClientRect();
    const before = event.clientY < rect.top + rect.height / 2 ||
      (event.clientY <= rect.bottom && event.clientX < rect.left + rect.width / 2);
    container.insertBefore(dragged, before ? target : target.nextSibling);
  });

  document.addEventListener("drop", function (event) {
    const container = event.target.closest(".order-chip-container");
    if (!dragged || !container || dragged.parentElement !== container) return;
    event.preventDefault();
    saveOrder(container);
  });

  document.addEventListener("dragend", function () {
    if (!dragged) return;
    const container = dragged.parentElement;
    dragged.classList.remove("dragging");
    saveOrder(container);
    dragged = null;
  });
})();
