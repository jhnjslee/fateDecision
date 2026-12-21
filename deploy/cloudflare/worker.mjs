const wasmHeaders = {
  "Content-Type": "application/wasm",
  "Content-Encoding": "gzip",
  "Cache-Control": "public, max-age=300",
};

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname !== "/index.wasm") return env.ASSETS.fetch(request);
    if (request.method === "HEAD") return new Response(null, { headers: wasmHeaders });
    if (request.method !== "GET") {
      return new Response(null, { status: 405, headers: { Allow: "GET, HEAD" } });
    }

    const parts = await Promise.all(
      [0, 1].map(index => env.ASSETS.fetch(new URL(`/wasm-part-${index}.bin`, url)))
    );
    if (parts.some(part => !part.ok)) {
      return new Response("Game file unavailable", { status: 502 });
    }

    const buffers = await Promise.all(parts.map(part => part.arrayBuffer()));
    return new Response(new Blob(buffers), { headers: wasmHeaders, encodeBody: "manual" });
  },
};
