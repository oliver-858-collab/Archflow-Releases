# Archflow 1.2 standalone offline desktop preview

This distribution shell packages the already public compiled Archflow WebAssembly engine and UI using Electron. It contains Chromium and does not require an installed browser, Python, development server, or internet connection for core modelling. It is not the native Tauri desktop engine. Cloud services are disabled; local MCP is optional and requires a separate Node.js 22+ installation, explicit pairing, and a supported client.

The shell keeps projects on the local device and serves its read-only compiled runtime at `127.0.0.1:5198`. Save working models as .af files. Browser-origin local workspace persists across restarts. No auto-updater, signing or notarization is included. Linux includes its own Chromium runtime; no separately installed browser or Python is needed. The earlier Linux browser preview uses a different local profile: export old work to .af before switching. Windows, Linux and macOS installer builds are development previews; check the release notes for which platform smoke tests passed.

The original Lapin MIT license and third-party runtime/asset notices are bundled under resources/web. The Electron runtime includes its separate license and Chromium third-party notices. The private Archflow source repository is not distributed. The package recipe redistributes the already public, checksum-pinned application runtime.

