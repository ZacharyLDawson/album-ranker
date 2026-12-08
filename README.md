# Album Ranker

A single-file HTML/CSS/JavaScript web app for ranking album tracks and exporting animated 60 fps ranking videos directly in the browser.

## Features
- **Album Search & Manual Entry**: Search albums via Apple Music / iTunes and Deezer APIs, or enter an album title, artist, tracklist, and cover image manually.
- **Interactive Track Rating**: Rate each track from `0` to `10` with sliders, live colour-coded scores (red → orange → yellow → green, with purple reserved for `10/10`), and automatic album average calculation.
- **Soundtrack & Audio Fades**: Preview tracks in-app, loop a track preview or upload your own audio file with a custom start offset, and configure independent fade-in and fade-out durations.
- **60 fps Video Export**: Records directly in the browser using HTML5 Canvas, Web Audio API, and `MediaRecorder` (MP4 where supported, WebM fallback):
  - **Landscape (`1920 × 1080`, 16:9)**
  - **Portrait (`1080 × 1920`, 9:16 TikTok)** with safe margins for TikTok's right-hand sidebar, header, and caption area.
- **Zero Build Step**: Everything runs in one self-contained `index.html` file.

## Usage
1. Open `index.html` in a modern browser (Chrome, Edge, Safari, or Firefox) or visit the hosted GitHub Pages URL.
2. Search for an album (or expand **Enter an album by hand**).
3. Rate the tracks, optionally pick a `♫` track or upload an audio file, choose your format and duration, and click **Make ranking video**.
4. Preview and download the generated `.mp4` / `.webm` video.

## Credits
Built with assistance from Claude and Google Antigravity.
