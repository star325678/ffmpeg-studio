# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [1.2.0] - 2026-12-26

### Added

- Live estimated output file size in the editor and conversion preview. The
  estimate updates with trim range, speed, CRF/bitrate, resolution, codec and
  audio settings, and is labelled as an estimate rather than a guarantee.
- FFmpeg engine hot-update from the System page. Users can check Gyan.dev's
  latest essentials release and install it online, or import a local FFmpeg
  ZIP. Candidate engines run version/encoder checks plus an H.264 + AAC
  encode/ffprobe smoke test before switching.
- Installed engine version list with one-click switch and rollback, including
  returning to the bundled engine. Active pointer persists in
  `data/engine/active.json`; old versions stay in `data/engine/versions/`.
- Failed engine candidates leave the active engine untouched. Only
  `ffmpeg.exe` and `ffprobe.exe` are extracted from an update ZIP; archive
  contents other than those files are never executed or unpacked.

### Changed

- Engine state is now dynamic instead of resolved once at startup. The
  running HTTP server swaps binary paths, version info, capabilities and encoders
  in memory after a validated update; queued/next jobs use the new engine while
  already-running tasks keep their existing process.
- Online downloads use the GitHub release asset API and have response, idle,
  size and total-time checks, with a local-ZIP fallback when the network fails.

## [1.1.0] - 2026-12-25

### Added

- Redesigned the interface around a warm, light-first visual system, with a
  restrained dark theme that can be toggled from the top bar and is remembered
  between sessions.
- New task-first dashboard: a clear import target, four common workflow
  presets, compact engine status, recent media, and recent jobs.
- Responsive layouts for the dashboard, conversion, editor, jobs, and media
  details down to a 390 px viewport.
- Accessible names for icon-only controls, keyboard activation for clickable
  rows/cards, and a focus trap that returns focus when the job dialog closes.
- The jobs API now reports inputs skipped by a batch (for example, a video with
  no audio track exported to MP3) so the UI can explain what happened.

### Changed

- Replaced the neon dark/hero-mockup styling with calmer typography, clearer
  action hierarchy, lighter cards, and less decorative chrome.
- Page headers no longer repeat the primary import button already available in
  the top bar; the empty media badge is hidden.
- Editing format cards and the settings panel are denser and easier to scan,
  with the command preview kept separate from form controls.
- Background job polling only redraws an unchanged jobs list when its data
  actually changes.

### Fixed

- Switching the editor from an audio/image file back to a video now resets the
  output format from M4A/JPG to MP4 instead of silently exporting audio/image
  by default.
- Fixed focus being lost on the jobs page when the dialog closed or when the
  idle list was rebuilt by polling.
- Partial batch exports no longer silently disappear: skipped files and their
  reasons are returned in `skipped` and shown as a toast.

## [1.0.1] - 2026-11-25

### Added

- Rebuilt single-file portable launcher with its C# source included in
  `portable/`, so the EXE is reproducible from this repository.
- Splash progress during first-run payload extraction.
- System-tray menu for opening the workspace, data/output folders, and exiting
  the server process tree.
- `portable/build-portable.ps1` builds the clean payload and the single-file
  EXE with an embedded payload resource.
- SHA-256 checksums for the directory build and the portable EXE.

### Changed

- Portable app payload now uses FFmpeg 9.1 and contains no machine-specific
  setup notes or test data.
- Portable versioned app directory is `%LOCALAPPDATA%\FFmpegStudio\app-1.0.1`;
  user data stays in `%LOCALAPPDATA%\FFmpegStudio\data`.
- Version bumped to 1.0.1 across the server, UI, package metadata, and docs.

### Fixed

- Removed the unreproducible 1.0.0 portable launcher and its stale 9.0.2
  embedded payload.
- Added zip-entry path validation when extracting the embedded payload.

## [1.0.0] - 2026-11-25

### Added

- First public release of FFmpeg Studio for Windows x64.
- Browser-based workspace for batch conversion, trimming/editing, filters,
  text watermarks, GIF creation, image export, and ffprobe media inspection.
- Job queue with live progress, speed, ETA, cancellation, logs, and downloads.
- Engine page with encoder/filter detection and a one-click H.264 + AAC self-test.
- Portable directory build with bundled Node.js 24.19.0 and FFmpeg 9.1.
- Source-build scripts: dependency download/verification, release packaging,
  and smoke test.
- English and Chinese documentation, security policy, and third-party notices.

### Changed

- FFmpeg engine updated from 9.0.2 to 9.1 (2026-11-20).
- Removed machine-specific setup notes from the distributed package.
- Replaced preview screenshots with clean FFmpeg 9.1 captures.

### Security

- Local-only HTTP server bound to `127.0.0.1`.
- Upload extension allowlist, filename sanitization, path traversal checks,
  and a restrictive Content Security Policy.

[1.1.0]: ../../releases/tag/v1.1.0
[1.0.1]: ../../releases/tag/v1.0.1
[1.0.0]: ../../releases/tag/v1.0.0
