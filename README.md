# Album Ranker

<img width="402" height="72" alt="image" src="https://github.com/user-attachments/assets/00ebedfb-93a7-42c6-856b-a56b9da343d3" />

A single-file HTML/CSS/JavaScript web app for rating album tracks and exporting animated 60 fps ranking videos or high-resolution ranking photos directly in the browser.

**Live site:** https://zacharyldawson.github.io/album-ranker/

## Features
- **Album Search & Manual Entry**: Searches Apple Music / iTunes (including artist discographies) with Deezer fallback for explicit releases, automatic deduplication, `show more` pagination, and **enter album manually** support. You can also replace the cover art and revert with **use original**.
- **Interactive Vinyl Turntable**: Preview 30s track snippets with a spinning vinyl record and a draggable tonearm needle.
- **Precision Track Rating**:
  - Switch between **`0–10`** and **`0–5`** scales and **`0.1`** (default) or **`0.5`** steps.
  - Fine-tune ratings with the slider, paired **`−` / `+`** stepper buttons, or tap/click-to-type score input (with automatic rounding and live colour-coded bars, reserving purple for a perfect score).
- **Soundtrack & Audio Fades**: Loop a `♫` track preview or upload a local audio file with a custom start offset and independent fade-in / fade-out durations.
- **60 fps Video & Photo Export**:
  - **Make ranking video**: Records directly in the browser using HTML5 Canvas, Web Audio API, and `MediaRecorder` (MP4 where supported, WebM fallback).
  - **Make ranking photo**: Instantly exports a `.png` snapshot of your final ranked tracklist and average score.
  - **Formats**: **16:9 (`1920 × 1080`)** and **9:16 TikTok (`1080 × 1920`)** with safe margins for TikTok's UI.
  - **Optional Spinning Vinyl**: Toggle whether the `33⅓ RPM` vinyl disc appears behind the album sleeve on exports.
- **Zero Build Step**: Everything runs in one self-contained `index.html` file.

## Usage
1. Open [the live site](https://zacharyldawson.github.io/album-ranker/) or `index.html` in a modern browser (Chrome, Edge, Safari, or Firefox).
2. Search for an album (or expand **enter album manually**).
3. Rate every track, optionally select a `♫` track or upload a local audio file, and choose your format (`16:9` or `9:16`) and vinyl option.
4. Click **make ranking video** (`.mp4` / `.webm`) or **make ranking photo** (`.png`), then preview and download.

## Credits
Built with assistance from Claude and Google Antigravity.
