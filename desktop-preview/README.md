# Archflow 1.5.1 Linux standalone offline development preview

This is the standalone Linux x86-64 packaging and automatic asset display update for the verified Archflow 1.5.1 application runtime (geometry engine 1.5.0 unchanged). Install the official DEB and launch the **Archflow** applications-menu entry or run `archflow-desktop`. The dedicated launcher resolves its installed executable relative to itself; the standard menu launches the installed application directly. Run `type -a archflow` if an old shell alias or local developer script shadows `archflow`. The installer deliberately does not alter unrelated, user-managed scripts, shell configuration, or projects.

Chromium, the WebAssembly BIM engine, and a pinned Node.js 22 runtime are bundled. The Linux package still needs its normal operating-system graphics and audio libraries. Core modelling, save and reopen need neither an internet connection nor a development environment, npm, Codex, a separate browser, or system Node. No changes to the approved web app.

Optional AI Connect: configure a compatible local MCP client to launch `archflow-mcp` with no arguments, then explicitly pair the open project in **AI Connect**. The bundled helper runs the local bridge using the private Node runtime. No separate downloaded bridge file, Node or npm is required. A unique port can be selected with `archflow-mcp --port 47942`. The app remains completely usable without an AI client. The browser-oriented bridge setup in the shared UI is not required on desktop.

The executable, runtime and dependencies are loaded from the installation; the application serves the static runtime only on 127.0.0.1:5198. No automatic updates. Existing 1.2 desktop local profiles are preserved by the same package name and app ID; save .af backups before updating. Older 1.0 browser profiles are separate.

The MIT upstream license and third-party runtime/asset notices are bundled in resources/web. Electron/Chromium and the pinned Node runtime retain their own licenses. Source remains private; this repository contains only packaging files and the compiled runtime distribution.
