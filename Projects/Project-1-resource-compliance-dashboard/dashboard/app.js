const view = document.body.dataset.view;
let last = null;
const esc = s => String(s ?? "missing").replace(/[&<>"]/g, c => `&#${c.charCodeAt(0)};`);
function card(i) {
  const fields = view === "inventory"
    ? { "Instance ID": i.id, "Private IP": i.private_ip, State: i.state, ...i.tags }
    : { "Missing tags": i.missing_tags.join(", ") || "none", "Public ports": i.public_ports.join(", ") || "none", State: i.state, "Nginx health": i.health };
  const lines = Object.entries(fields).map(([k, v]) => `<p>${k}: <strong>${esc(v)}</strong></p>`).join("");
  return `<article class="${esc(i.status)}"><b class="badge">${esc(i.status)}</b><h2>${esc(i.name)}</h2>${lines}</article>`;
}
async function poll() {
  try {
    const r = await fetch("status.json", { cache: "no-store" });
    if (!r.ok) throw new Error();
    last = await r.json();
    document.getElementById("rows").innerHTML = last.instances.map(card).join("");
    document.getElementById("time").textContent = "Last successful collection (UTC): " + last.collected_at;
    document.getElementById("warn").hidden = Date.now() - new Date(last.collected_at) < 120000;
  } catch {
    document.getElementById("warn").hidden = false;
  }
}
poll();
setInterval(poll, 10000);
