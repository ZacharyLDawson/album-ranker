# /10 rebrand — implementation handoff

Status: visual rebrand implemented on development, 17 December 2026; live preview and manual infrastructure review remain. Do not treat this plan as approval to release, rename infrastructure, buy a domain, change auth settings, or deploy a worker. Remove this file and its AGENTS.md reference once the remaining approved migration/review tasks are complete.

## Agreed identity
- Visible brand: `/10`; spoken/searchable name: Slash Ten / slash10. Candidate domain: slash10.fm (availability and trademark clearance not verified).
- Use the existing website font stack (SF Mono, JetBrains Mono, IBM Plex Mono, monospace), existing 600 weight and 16px header size, and the existing blinking cursor. Do not use the earlier blocky custom logo or sidebar mockup.
- Keep the existing 940px layout, top navigation, monochrome dark/light themes, rating gradients (purple only for perfect score), shared row typography, odometer/cascade/FLIP animations and all functional elements. Read AGENTS.md every session.
- Social avatar: centered static /10 in the same mono font, white on black, no cursor, 1080x1080 PNG with circle-safe margins. Provide scalable SVG and small favicon variants; verify at 32px, light and dark.

## Phase 1 — visual rebrand, existing URLs
- [x] Fetch current development index.html and AGENTS.md. Compare actual main/development files, not just merge-base statistics. Record starting SHAs and preserve main-only changes.
- [x] index.html: page title (retain experimental distinction on development), og:title and relevant metadata, header .cli-logo text, search-page h1, settings intro, comparison and discography canvas heading strings (currently branded album-ranker), and any other visible brand strings. Review export/share filenames and labels for safe slash10 slugs (never use a slash in a filename). Do not replace generic references to ranking albums.
- [x] Add favicon link and actual asset; update logo.png for README, create social profile PNG and logo SVG; keep cursor CSS/animation and existing sizing, use theme-aware text for live header.
- [x] Update privacy.html brand/title/footer; preserve actual operator/contact and legal content, verification file and relative links. Review whether social/privacy descriptions accurately reflect current features, without inventing commitments.
- [x] README.md: brand, logo alt text, open-site and privacy links (current URLs until cutover); document current features concisely for release.
- [x] AGENTS.md: new brand and approved design rules, retain actual URLs/branch workflow until migration. Avoid global find/replace.
- [x] Check worker repository/location separately: development tree contains no worker source. Existing SHARE_ENDPOINT is https://album-ranker-share.matte96.workers.dev. Review generated HTML, Open Graph site name/title, fallback metadata, headers, filenames, logo, and website links in the actual deployed worker source. Preserve API contract, stored media, URL tokens, KV bindings, CORS and 20 MiB/365-day limits. Do not deploy without approval; keep old shared URLs working.

## Implementation record — 17 December 2026
- Visual rebrand commit `ca591e115eab1cfa986e5709310be48438197b50` deployed successfully to https://album-ranker-experimental.pages.dev/. Main remains unchanged. Three inline scripts parsed successfully; IDs, fonts, storage key references, auth redirects and share endpoint verified unchanged. Browser-level interaction testing remains pending.
- JetBrains Mono SemiBold outlines used for `logo.svg`, `favicon.svg`, `profile.svg`, `logo.png`, and 1080x1080 `profile.png`. Downloadable PNG variants are available in the repository. Site header retains original live font stack and cursor.
- Cloudflare share Worker `album-ranker-share`: version 7 (`d68f0b98-37d5-400f-8d3c-40ed154fe65c`) uploaded but not deployed. Only five visible `album-ranker` string occurrences changed to `/10`; existing module name, SHARES KV binding (strict inheritance), API contract, URLs, media logic and expiry retained. Version 6 (`aa827ab5-a3af-4d40-a00c-10a424097335`) is still deployed at 100%. Deploy version 7 only when stable branding is approved, then verify a known existing share and a new export; roll back to version 6 if necessary. No worker rename required.
- Supabase project remains healthy; no database, project-name, authentication or redirect changes were needed for visual branding. Optional display name change via dashboard; leave project ref unchanged.
- Before any repo rename, review new URL allowlisting and old-link compatibility below. Repo rename, domain decision, Google consent branding, stable release and actual interactive testing remain outstanding. Keep this plan until these agreed steps are completed or explicitly waived, then delete it and its AGENTS.md reference.

## Branch consolidation and logo quality
- Experimental history merged into development; all experimental-only frontend differences were older branding, redirect, favourite sync, pagination or feed copy superseded by development. Both branch refs are aligned at consolidation; use development thereafter.
- README restores current main feature descriptions and uses scalable logo.svg. Raster logo is antialiased 2560×1040, profile 1080×1080, OAuth logo 256×256. Google verification file unchanged. No changes to live production or auth settings.
- Google verification pending: check exact status in Branding/Verification Center. Existing stable homepage is still old brand; do not submit a mismatched name or change URLs during an active review. Confirm Search Console ownership and new Supabase redirect before repository rename.

## Approved stable release
- Owner approved production release and Worker version 7 deployment. Stable frontend retains the current `/album-ranker/` URL and also recognizes `/slash10/` on the same GitHub Pages origin for OAuth and profile links once renamed; owner reports the new URL is allowlisted. Keep old allowlist entries during migration. Repository rename is still manual; old GitHub Pages links are not automatically redirected. Google branding verification is deferred per owner.

## Compatibility boundaries — do not rename
- Keep existing Supabase project ref bdthokuoueyjekhkcgii, API URL, auth users and IDs, rankings, profiles, followers, blocks, RPCs, RLS and schema names (including album_ranker_private). Display-name rename of the project is optional only; no new project, database migration or key rotation needed for branding.
- Preserve local/session storage keys: albumRanker_settings_v1, albumRanker_v1_session, albumRanker_v1_hist_*, albumRanker_draft_v1_*, albumRanker_googleReturn_v1, and any other persisted keys. Do not rename them merely for branding. Review Supabase client storage key as well.
- Preserve production and experimental AUTH_REDIRECT until URL migration is approved. Google OAuth, email signup confirmation, profile share and feed profile links currently depend on AUTH_REDIRECT. Consider separating canonical public profile URL from login return URL only if needed for the migration.
- Supabase migration audit: live migration registry currently contains 20261216174619 and 20261216175450, also in development. Previous new-rankings-only feed SQL was applied directly; reconcile live function/column definitions and record missing migrations separately before any future schema rebuild. Do not rerun DDL blindly.

## Phase 2 — validation and experimental review
- [ ] Test JS syntax, HTML IDs and asset paths, mobile/desktop layout, light/dark/reduced motion, search/rate/audio/export, header reveal and cursor.
- [ ] Test cloud account sign-in/out and username onboarding, saved rankings, favourites, guest draft recovery, profile visibility, follows and new-only feed using safe fixtures/test accounts. Preserve paginated reads and atomic favourite updates now in development but missing from main.
- [ ] Check PNG/video all relevant formats, /5 and /10, comparison and discography branding; share preview metadata and links. Confirm score animations and no regression to perfect-score colours.
- [x] Commit to development only, inspect Cloudflare deployment, provide https://album-ranker-experimental.pages.dev/ to owner. No main release without explicit approval.

## Phase 3 — optional URL/repository migration (separate owner approval)
- GitHub permits repo renames via Settings > General > Repository name > Rename. Proposed repo slug slash10 (confirm owner namespace availability). Git history/branches stay intact, repository URLs normally redirect, but GitHub Pages project site URLs do not. Do not assume old /album-ranker/ links survive. Connected GitHub tool has no repository rename action; owner/admin dashboard required.
- Prefer securing a stable custom domain first if owner wants one; verify availability, cost, name conflicts, DNS/HTTPS and GitHub Pages settings. No purchases authorized. Otherwise plan target https://zacharyldawson.github.io/slash10/.
- [ ] Inventory current URLs, old profile links, existing media share URLs, search verification, README/privacy, og:url, GitHub nav link, AUTH_REDIRECT and worker canonical/back links. Plan old-URL redirect/compatibility before rename; GitHub warns reusing old repo name removes repo redirects. Avoid creating old-name redirect repo without explicit tradeoff approval.
- [ ] Prepare Supabase Auth URL Configuration: add exact new allowed redirect URL before switching frontend; retain old production and experimental URLs during transition. Change Site URL to new production only at cutover; review email templates. Google Cloud consent screen app name/logo/homepage/privacy policy and authorized domains may need owner update/verification. Keep existing Supabase Google callback and OAuth client credentials if project ref unchanged. Do not change Google OAuth settings merely for cosmetic rename. Check dashboards; connector cannot read/write these auth settings directly.
- [ ] Verify Cloudflare Pages GitHub integration still targets development after rename; reconnect if necessary. Keep current pages.dev hostname for continuity unless separately approved. Keep worker hostname and KV for old shares; a branded hostname can be an alias later if desired.
- [ ] Browser storage is origin-scoped: path-only GitHub Pages rename is same origin, but custom domain or new pages.dev hostname means different origin, local guest ratings/drafts/preferences and auth sessions will not automatically transfer. Offer safe export/import or migration/reauth plan before domain cutover. Never put auth tokens in URLs.
- [ ] Coordinate new deployment, links, auth allowlist/default URL, old-link handling, Google consent/verification and privacy links; test on new URL before retiring old one. Confirm backups, rollback commit and old redirect settings. GitHub rename rollback does not guarantee URL continuity; prefer staged migration.
- [ ] Release only with owner approval, preserving main's changes and correct production OAuth routing. Keep development as the persistent experimental branch, not the historical branch named experimental.

References: https://docs.github.com/en/repositories/creating-and-managing-repositories/renaming-a-repository ; https://supabase.com/docs/guides/auth/redirect-urls .
