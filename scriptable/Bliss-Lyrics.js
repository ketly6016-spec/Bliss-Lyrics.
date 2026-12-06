// Bliss Lyrics — Scriptable Home Screen widget
// Run once inside Scriptable to choose a song, then add this script as a widget.

const fm = FileManager.local();
const dataPath = fm.joinPath(fm.documentsDirectory(), "bliss-lyrics-song.json");
const API = "https://bliss-lyrics.ketly6016.workers.dev/api/lyrics";

async function chooseSong() {
  const alert = new Alert();
  alert.title = "Bliss Lyrics";
  alert.message = "Enter the song you want the widget to display.";
  alert.addTextField("Song title", "");
  alert.addTextField("Artist", "");
  alert.addAction("Save song");
  alert.addCancelAction("Cancel");
  const choice = await alert.present();
  if (choice === -1) return null;
  const song = {
    track: alert.textFieldValue(0).trim(),
    artist: alert.textFieldValue(1).trim()
  };
  if (!song.track || !song.artist) {
    const a = new Alert();
    a.title = "Missing details";
    a.message = "Enter both the song title and artist.";
    a.addAction("OK");
    await a.present();
    return null;
  }
  fm.writeString(dataPath, JSON.stringify(song));
  return song;
}

async function loadSong() {
  if (!fm.fileExists(dataPath)) return null;
  try { return JSON.parse(fm.readString(dataPath)); }
  catch (_) { return null; }
}

async function makeWidget() {
  const w = new ListWidget();
  w.backgroundColor = new Color("#101024");
  w.setPadding(12, 14, 12, 14);

  const heading = w.addText("📀 BLISS LYRICS");
  heading.font = Font.boldSystemFont(13);
  heading.textColor = new Color("#D9C8FF");

  let song = await loadSong();
  if (!config.runsInWidget) {
    const updated = await chooseSong();
    if (updated) song = updated;
  }

  w.addSpacer(8);
  if (!song) {
    const hint = w.addText("Open Scriptable and run this script to choose a song.");
    hint.font = Font.systemFont(12);
    hint.textColor = Color.white();
    w.addSpacer();
    w.url = "scriptable://run?scriptName=Bliss%20Lyrics";
    return w;
  }

  const title = w.addText(song.track);
  title.font = Font.semiboldSystemFont(14);
  title.textColor = Color.white();
  title.lineLimit = 1;

  const artist = w.addText(song.artist);
  artist.font = Font.systemFont(11);
  artist.textColor = new Color("#B9B3CC");

  w.addSpacer(8);
  try {
    const url = API + "?track=" + encodeURIComponent(song.track) +
      "&artist=" + encodeURIComponent(song.artist);
    const req = new Request(url);
    req.timeoutInterval = 15;
    const result = await req.loadJSON();

    let lyrics = result.plainLyrics || result.syncedLyrics || "";
    lyrics = lyrics.replace(/\r/g, "").replace(/\[\d{2}:\d{2}(?:\.\d{1,3})?\]/g, "");
    const lines = lyrics.split("\n").map(x => x.trim()).filter(Boolean);
    const excerpt = lines.slice(0, config.widgetFamily === "large" ? 8 : 4);
    if (excerpt.length) {
      for (const line of excerpt) {
        const t = w.addText(line);
        t.font = Font.systemFont(11);
        t.textColor = new Color("#F1EEFA");
        t.lineLimit = 1;
      }
    } else {
      const t = w.addText("Lyrics not found. Try another song.");
      t.font = Font.systemFont(11);
      t.textColor = new Color("#F1EEFA");
    }
  } catch (e) {
    const t = w.addText("Couldn't load lyrics. Check your connection and refresh.");
    t.font = Font.systemFont(11);
    t.textColor = new Color("#F1EEFA");
  }

  w.addSpacer();
  const footer = w.addText("Run Bliss Lyrics in Scriptable to change song");
  footer.font = Font.systemFont(8);
  footer.textColor = new Color("#8E88A6");
  w.refreshAfterDate = new Date(Date.now() + 30 * 60 * 1000);
  w.url = "scriptable://run?scriptName=Bliss%20Lyrics";
  return w;
}

const widget = await makeWidget();
if (config.runsInWidget) {
  Script.setWidget(widget);
} else {
  await widget.presentMedium();
}
Script.complete();
