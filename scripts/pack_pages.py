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
loader = root / "wasm-loader.js"
loader.write_text(f"""// Load the original Godot engine, compressed for Cloudflare Pages.
(() => {{
  const nativeFetch = window.fetch.bind(window);
  const engineUrl = new URL("index.wasm", document.baseURI).href;
  window.fetch = async (input, init) => {{
    const requested = new URL(input instanceof Request ? input.url : input, document.baseURI);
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
marker = '<script src="index.js">'
assert marker in data, "Godot cambió la plantilla HTML"
data = data.replace(marker, '<script src="wasm-loader.js"></script>\n\t' + marker, 1)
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
