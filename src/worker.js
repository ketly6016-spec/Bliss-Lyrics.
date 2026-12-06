const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
  "Cache-Control": "no-store"
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json; charset=utf-8" }
  });
}

async function lyricsLookup(url) {
  const track = (url.searchParams.get("track") || "").trim();
  const artist = (url.searchParams.get("artist") || "").trim();
  const album = (url.searchParams.get("album") || "").trim();
  const duration = Number(url.searchParams.get("duration") || 0);
  if (!track || !artist) {
    return json({ found: false, error: "Track and artist are required." }, 400);
  }
  const upstream = new URL("https://lrclib.net/api/get");
  upstream.searchParams.set("track_name", track);
  upstream.searchParams.set("artist_name", artist);
  if (album) upstream.searchParams.set("album_name", album);
  if (Number.isFinite(duration) && duration > 0) {
    upstream.searchParams.set("duration", String(Math.round(duration)));
  }
  const response = await fetch(upstream, {
    headers: { "User-Agent": "BlissLyrics/1.0 (music companion)", "Accept": "application/json" }
  });
  if (response.status === 404) {
    return json({ found: false, source: "LRCLIB", message: "No matching lyrics were found." });
  }
  if (!response.ok) {
    return json({ found: false, error: "Lyrics provider is temporarily unavailable.", providerStatus: response.status }, 502);
  }
  const data = await response.json();
  return json({
    found: true,
    source: "LRCLIB",
    track: data.trackName,
    artist: data.artistName,
    album: data.albumName,
    duration: data.duration,
    syncedLyrics: data.syncedLyrics || null,
    plainLyrics: data.plainLyrics || null
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: corsHeaders });

    try {
      if (url.pathname === "/api/health" && request.method === "GET") {
        return json({
          ok: true,
          app: "Bliss Lyrics",
          version: "1.0.0",
          capabilities: {
            lyrics: "LRCLIB-enabled",
            synchronizedLyrics: "when-provider-data-exists",
            musicRecognition: "not-configured",
            transcription: "not-configured",
            playbackDetection: "not-available-from-this-worker"
          }
        });
      }

      if (url.pathname === "/api/lyrics" && request.method === "GET") {
        return await lyricsLookup(url);
      }

      if ((url.pathname === "/api/identify" || url.pathname === "/api/transcribe") && request.method === "POST") {
        return json({
          error: url.pathname.endsWith("identify")
            ? "Music recognition is not configured on this deployment."
            : "Audio transcription is not configured on this deployment."
        }, 503);
      }

      if (url.pathname === "/mcp-info" && request.method === "GET") {
        return json({
          transport: "not-hosted-by-this-worker",
          note: "The existing MCP package uses stdio and must be deployed separately to an MCP-compatible host.",
          availableHttpApi: ["/api/health", "/api/lyrics"]
        });
      }

      if (env.ASSETS) return env.ASSETS.fetch(request);
      return json({ error: "Not found" }, 404);
    } catch (error) {
      return json({ found: false, error: "Unexpected server error." }, 500);
    }
  }
};
