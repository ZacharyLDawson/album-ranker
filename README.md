# Album Ranker

<p align="center">
  <img src="logo.png" alt="album-ranker" width="402" />
</p>

A browser-based album rating tool for creating animated ranking videos, high-resolution ranking images and shareable links. Rate tracks, customise your exports and save rankings to your account.

**Live site:** https://zacharyldawson.github.io/album-ranker/

## Features

### Album search and track ratings
- Search Apple Music / iTunes and Deezer by album or artist, including queries such as `album by artist`.
- Parallel searches, artist-ID matching, popularity-based relevance ranking, special-character matching (e.g. ASAP / A$AP), duplicate filtering, caching and **show more** pagination.
- Artist discography lookup and manual album entry, with custom cover art and **use original** support.
- Interactive spinning vinyl turntable, draggable tonearm and track previews where available.
- Rate tracks on a **0–10** or **0–5** scale with **0.1** or **0.5** increments using sliders, stepper buttons or direct score entry.
- Sort by original tracklist or score, with live averages and colour-coded ratings. Purple is reserved for a perfect score.

### Audio editing
- Choose no music, a looping track preview or a local audio file.
- Interactive waveform with draggable start/end boundaries, a seekable playhead and audio auditioning.
- Independent adjustable fade-in and fade-out, enabled by default at 0.5 and 1.5 seconds respectively.
- Custom video duration from 8 to 180 seconds (default 20 seconds).

### Video and image exports
- Animated video export targeting 60 fps on desktop, with reduced frame rates on mobile where applicable.
- MP4 encoding through WebCodecs where supported, with browser recording and format fallbacks (including WebM).
- High-resolution PNG ranking photos and video previews before downloading.
- Three aspect ratios: **16:9 landscape**, **9:16 TikTok** (with interface-safe margins) and **1:1 square**.
- Four resolution presets, adjusted to the selected aspect ratio:

| Preset | Landscape dimensions |
| --- | --- |
| 720p | 1280 × 720 |
| 1080p (default) | 1920 × 1080 |
| 1440p | 2560 × 1440 |
| 2160p / 4K | 3840 × 2160 |

- Blurred album artwork, black, light, paper and custom-colour backgrounds.
- Optional spinning 33⅓ RPM vinyl behind the album sleeve.
- Local video downloads retain the selected export resolution; sharing uses a separate size-constrained encode when necessary.

### Sharing
- Generate a shareable link for an exported ranking using **copy share link**.
- Cloudflare Worker and KV storage serve shared media, preview images and social metadata for compatible platforms such as Discord.
- Video sharing targets 1080p at 60 fps, using adaptive bitrate to fit within a 20 MiB upload limit (approximately 18 MB target).
- Shared media is configured to expire after 365 days. Anyone with a share link can access its media.

### Accounts and saved rankings
- Optional Google OAuth and email/password authentication through Supabase.
- Persistent sessions with automatic token refreshing.
- Save exported rankings and subsequent edits, with account-specific cloud storage and local caching.
- Reopen, edit and delete saved rankings; filter by search or sort by score, date or title.
- Account statistics include albums rated, tracks rated and average score.
- Cloud synchronisation is designed to make saved rankings available across devices, with pending-write retries and visible sync errors.
- Supabase row-level security policies are configured to restrict rankings to their owning account.

### Interface
- Responsive monochrome terminal-style interface with mobile navigation.
- No frontend build step; the main application is contained in `index.html`.
- Account registration is not required for rating albums or exporting locally.

## Usage

1. Open the [live site](https://zacharyldawson.github.io/album-ranker/) in a modern browser.
2. Search for an album or expand **enter album manually**.
3. Rate each track and optionally choose a soundtrack using the `♫` button or upload your own audio.
4. Adjust the waveform, fades, export duration, aspect ratio, resolution, background and vinyl option.
5. Click **make ranking video** or **make ranking photo**, then preview and download the result.
6. Optionally click **copy share link** to share your export.
7. Sign in through **account** to save rankings to the cloud and manage previously saved albums.

## Technical overview

| Component | Technology |
| --- | --- |
| Frontend | HTML, CSS and JavaScript |
| Music metadata and previews | Apple iTunes Search API and Deezer API |
| Rendering and audio | HTML Canvas and Web Audio API |
| Video encoding | WebCodecs, MP4 muxer and MediaRecorder fallback |
| Authentication and database | Supabase Auth and PostgreSQL |
| Sharing | Cloudflare Workers and KV |
| Hosting | GitHub Pages |

## Running locally

No package installation or compilation is required for the frontend. Serve the repository with a static HTTP server or deploy it to GitHub Pages. Internet access is required for external music APIs, authentication, CDN libraries and cloud sharing. OAuth redirects, Supabase configuration and the share worker endpoint must be configured for your own deployment if you fork the project.

Browser support for codecs, audio previews, high-resolution rendering and frame rates varies. Chrome or Edge is recommended for WebCodecs-based MP4 exports. Mobile devices may use lower frame rates to reduce resource usage.

## Current authentication status

Google sign-in, session persistence and cloud saving have been tested on the hosted application. Cross-device loading, email registration and account isolation still require end-to-end testing. Public Google OAuth branding verification is pending.

## Privacy

Read the [Privacy Policy](https://zacharyldawson.github.io/album-ranker/privacy.html) for information about account data, saved rankings, shared media and third-party services.