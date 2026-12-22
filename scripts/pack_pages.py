"""Compress the actual Godot WebAssembly and decode it before Godot loads it."""
import gzip
import hashlib
from pathlib import Path
import sys

root = Path(sys.argv[1]).resolve()
wasm = root / "index.wasm"
html = root / "index.html"
assert wasm.is_file() and html.is_file()
original = wasm.read_bytes()
assert original.startswith(b"\x00asm")
digest = hashlib.sha256(original).hexdigest()[:16]
packed = root / f"engine-{digest}.bin"
packed.write_bytes(gzip.compress(original, compresslevel=9, mtime=0))
assert gzip.decompress(packed.read_bytes()) == original
pck = root / "index.pck"
parts = []
if pck.stat().st_size > 24 * 1024 * 1024:
    original_pck = pck.read_bytes()
    for i in range(0, len(original_pck), 8 * 1024 * 1024):
        part = root / f"pack-{hashlib.sha256(original_pck).hexdigest()[:12]}-{len(parts)}.bin"
        part.write_bytes(original_pck[i:i+8*1024*1024])
        parts.append(part.name)
    assert b"".join((root / p).read_bytes() for p in parts) == original_pck
    pck.unlink()
loader = root / "wasm-loader.js"
loader.write_text(f"""// Load the original Godot engine, compressed for Cloudflare Pages.
(() => {{
  const nativeFetch = window.fetch.bind(window);
  const engineUrl = new URL("index.wasm", document.baseURI).href;
  window.fetch = async (input, init) => {{
    const requested = new URL(input instanceof Request ? input.url : input, document.baseURI);
    const parts = {parts!r};
    if (parts.length && requested.origin === location.origin && requested.pathname === new URL("index.pck", document.baseURI).pathname) {{
      const buffers = await Promise.all(parts.map(async (part) => {{
        const response = await nativeFetch(new URL(part, document.baseURI), init);
        if (!response.ok) throw new Error("Pack incompleto: " + response.status);
        return response.arrayBuffer();
      }}));
      const size = buffers.reduce((n,b) => n+b.byteLength,0);
      return new Response(new Blob(buffers), {{headers: {{"Content-Type":"application/octet-stream","Content-Length":String(size)}}}});
    }}
    if (requested.origin + requested.pathname !== new URL(engineUrl).origin + new URL(engineUrl).pathname)
      return nativeFetch(input, init);
    const packed = await nativeFetch(new URL("{packed.name}", document.baseURI), init);
    if (!packed.ok) throw new Error("No se pudo cargar el motor: " + packed.status);
    const raw = await new Response(packed.body.pipeThrough(new DecompressionStream("gzip"))).arrayBuffer();
    if (raw.byteLength !== {len(original)}) throw new Error("Motor incompleto");
    return new Response(raw, {{headers: {{"Content-Type": "application/wasm", "Content-Length": String(raw.byteLength)}}}});
  }};
}})();
""", encoding="utf-8")
data = html.read_text(encoding="utf-8")
# Use the whole display on cutout-capable mobile browsers. The OS may
# still reserve a physical cutout on devices which disallow edge-to-edge.
data = data.replace("initial-scale=1.0", "initial-scale=1.0, viewport-fit=cover")
data = data.replace("</style>", "html,body{width:100%;height:100%;background:#171421;overflow:hidden}\n#canvas{position:fixed;inset:0;display:block;width:100%;height:100%;margin:0}\n</style>", 1)
marker = '<script src="index.js">'
assert marker in data, "Godot cambió la plantilla HTML"
data = data.replace(marker, '<script src="wasm-loader.js"></script>\n\t' + marker, 1)
# Fullscreen is requested only from a user gesture (Android browser policy).
fullscreen = root / "fullscreen.js"
fullscreen.write_text("""(() => {
  function init() {
    const button = document.createElement("button");
    button.type = "button";
    button.textContent = "⛶";
    button.title = "Pantalla completa";
    button.setAttribute("aria-label", "Pantalla completa");
    Object.assign(button.style, {
      position: "fixed", right: "max(8px, env(safe-area-inset-right))",
      bottom: "max(21vh, calc(env(safe-area-inset-bottom) + 56px))",
      zIndex: "10000", width: "44px", height: "44px",
      border: "1px solid #a98a55", borderRadius: "9px",
      background: "#141827dd", color: "#fff", fontSize: "24px",
      touchAction: "manipulation", cursor: "pointer"
    });
    const active = () => document.fullscreenElement || document.webkitFullscreenElement;
    const refresh = () => {
      button.textContent = active() ? "×" : "⛶";
      button.title = active() ? "Salir de pantalla completa" : "Pantalla completa";
      button.setAttribute("aria-label", button.title);
    };
    button.addEventListener("click", async () => {
      try {
        if (active()) {
          const exit = document.exitFullscreen || document.webkitExitFullscreen;
          if (exit) await exit.call(document);
        } else {
          const el = document.documentElement;
          const request = el.requestFullscreen || el.webkitRequestFullscreen;
          if (!request) throw new Error("No compatible");
          await request.call(el);
          try { if (screen.orientation && screen.orientation.lock) await screen.orientation.lock("landscape"); } catch (_) {}
        }
        refresh();
      } catch (_) {
        button.title = "El navegador no permite pantalla completa aquí. Abre el juego en una pestaña normal.";
        button.setAttribute("aria-label", button.title);
        alert(button.title);
      }
    });
    document.addEventListener("fullscreenchange", refresh);
    document.addEventListener("webkitfullscreenchange", refresh);
    document.body.appendChild(button);
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", init);
  else init();
})();\n""", encoding="utf-8")
assert "</body>" in data
data = data.replace("</body>", '<script src="fullscreen.js"></script>\n</body>', 1)
html.write_text(data, encoding="utf-8")
wasm.unlink()
(root / "_headers").write_text(f"""/*
  X-Content-Type-Options: nosniff
  Cache-Control: no-cache
/{packed.name}
  Cache-Control: public, max-age=31536000, immutable
  Content-Type: application/octet-stream
""", encoding="utf-8")
limit = 25 * 1024 * 1024
for file in root.rglob("*"):
    if file.is_file():
        assert file.stat().st_size <= limit, f"{file.name} supera los 25 MiB"
        print(f"{file.name}: {file.stat().st_size:,} bytes")
print(f"WebAssembly: {len(original):,} -> {packed.stat().st_size:,} bytes, compresión verificada.")
