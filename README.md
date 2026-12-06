# Bliss Lyrics — Cloudflare deployment

A lightweight Cloudflare Worker and static web app for looking up existing lyrics.

## Cloudflare Workers Builds settings
- Build command: `npm install`
- Deploy command: `npm run deploy`
- Preview command: `npx wrangler dev`
- Preview builds: enabled
- Cloudflare Access: disabled for this public API

## Local development
Requires Node.js 20+.
```sh
npm install
npm run dev
npm run deploy
```

## Endpoints
- `GET /api/health` — health and capability status.
- `GET /api/lyrics?track=...&artist=...` — exact metadata lookup against LRCLIB; returns synchronized lyrics when available, otherwise plain lyrics.
- `POST /api/identify` and `POST /api/transcribe` — explicitly return 503 until real provider adapters are installed.

The static frontend is served from `public/index.html`.

## Not implemented in this deployment
This Worker does not detect playback inside Spotify, YouTube Music, Audiomack or other apps. It does not perform music fingerprinting or speech-to-text. iOS does not expose a general API for reading another app's protected audio. Foreground microphone recognition requires a native iOS integration and a recognition provider. A Home Screen widget also requires a separately built and signed iOS app.

The separate MCP source package uses stdio transport; it is not automatically hosted by this Worker.

## Rights and privacy
LRCLIB controls catalogue availability and lyric accuracy. Do not store or redistribute copyrighted lyrics without the necessary rights. Ask for microphone access only during an explicit listening session.
