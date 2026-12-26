<div align="center">

<img src="media/archflow.svg" width="88" alt="Archflow logo">

# Archflow 1.0

### Model-driven architectural design, drafting and documentation

**Design the building. Develop the drawings. Coordinate the details.**

AEC / BIM · 2D/3D design · Version 1.0 development preview

[Try in your browser](https://archflow-demo-one.vercel.app/) · [Download 1.0](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.0.0) · [Report an issue](https://github.com/oliver-858-collab/Archflow-Releases/issues)

</div>

---

## Overview

Archflow is a building design and documentation workspace that brings precise architectural drafting, editable 3D modelling and building information together. Move from initial plans to model views, interior layouts, drawing sheets and building schedules, with coordinated information in one project.

The project is under active development. This is the public distribution and feedback repository; the development source repository is separate and private.

## Explore Archflow

| Workflow | What the application is designed to support |
| --- | --- |
| Architectural design | Editable walls, levels, floors, doors, windows, roofs and other building elements. |
| Drafting | Precision drawing, lineweights, hatches, dimension styles, leaders, tags and markers. |
| Interiors | Furniture and reusable components, cabinetry, material libraries, room styling and saved cameras. |
| Roof modelling | Roof planes, framing geometry, eaves, fascia, soffits, gutter systems and downpipes. |
| Documentation | Model-linked plans, sections and elevations, paper layouts, title blocks and sheet registers. |
| BIM and coordination | IFC-oriented model information, scheduling, quantity takeoff and pre-issue checks. |

These are development-preview workflows. Some tools may remain incomplete, have performance limitations or behave differently between web and desktop builds.

## Try or download Archflow

Visit [Releases](https://github.com/oliver-858-collab/Archflow-Releases/releases) for the latest published builds, available artifacts, checksums and installation instructions. The [public browser demo](https://archflow-demo-one.vercel.app/) requires no GitHub or Vercel login. Private projects and the owner’s private ChatGPT integration are not included.

| Platform | Package / access | Status |
| --- | --- | --- |
| Web | [Open browser demo](https://archflow-demo-one.vercel.app/) | Public development preview |
| Linux (x86-64) | [Offline preview .deb](https://github.com/oliver-858-collab/Archflow-Releases/releases/download/v1.0.0/Archflow-1.0.0-Offline-Preview-Linux-x64.deb) | Published; browser/WASM desktop preview |
| Windows (x64) | [Setup .exe](https://github.com/oliver-858-collab/Archflow-Releases/releases/download/v1.0.0/Archflow-1.0.0-Offline-Preview-Windows-x64-Setup.exe) | Published; installed and tested on Windows x64 |
| macOS (Intel) | [Intel .dmg](https://github.com/oliver-858-collab/Archflow-Releases/releases/download/v1.0.0/Archflow-1.0.0-Offline-Preview-macOS-Intel.dmg) | Published; mounted app tested on Intel macOS |
| macOS (Apple silicon) | Standalone desktop installer | Queued; not yet released |

Only assets actually attached to a release count as published installers. Download the package matching your operating system and CPU architecture. If a package is missing, it has not been published for that platform. The automatic “Source code” archives attached by GitHub contain this distribution repository's public files, not the private application source.

### Install on Linux

Download the 23 MB amd64 .deb and its [SHA-256 checksum](https://github.com/oliver-858-collab/Archflow-Releases/releases/download/v1.0.0/SHA256SUMS.txt). From the download directory:

```sh
sha256sum -c SHA256SUMS.txt
sudo apt install ./Archflow-1.0.0-Offline-Preview-Linux-x64.deb
archflow-preview
```

The offline preview uses an installed Chromium/Chrome window and Python 3.9+ (optional local MCP requires Node.js 22+). The packaged modelling engine was tested by opening, saving, restarting and reopening a synthetic project with external network requests blocked. The package is unsigned and does not yet have native installer-level or physical desktop-menu verification. Update manually through [Releases](https://github.com/oliver-858-collab/Archflow-Releases/releases).

### Install on Windows

Download the 145 MB x64 NSIS setup from [version 1.0](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.0.0). It includes its own Electron browser engine and local modelling engine; no separate Chromium or Python installation is required. The setup is unsigned and not yet Authenticode-signed. Verify its checksum and install only from this official release page. The installed app passed synthetic model creation, save, restart and reopen checks on a Windows x64 runner.

### Install on macOS (Intel)

Download the Intel DMG from [version 1.0](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.0.0), verify its checksum, open the DMG and copy Archflow into Applications. Requires macOS 13+. The mounted app passed model creation, save, restart and reopen checks on an Intel macOS runner. The development preview is not Developer ID signed or notarized; Gatekeeper may block it. The separate Apple Silicon installer is pending platform verification.

### Before installing

- Check the release notes, platform compatibility, known issues and published checksums.
- Close other memory-intensive applications if working on a modest computer. Performance depends on model size, memory, CPU and graphics hardware.
- Use only official release assets and keep your project backups before installing an update.
- The web preview requires a modern desktop browser with WebAssembly and functional WebGL support. It is not intended for dependable mobile authoring.

### Getting started

1. Open Archflow and start a blank single-storey building or a simple practice project.
2. Create walls and openings, then explore the model in 3D.
3. Add materials, rooms, dimensions and other annotations.
4. Create linked drawing views, arrange sheets and examine the schedules.
5. Save your project and verify it after reopening.

The native project extension is `.af`. Keep separate backups before testing an update or importing another format. Do not treat the web preview as the only copy of your work.

## Release quality and known limitations

Archflow is **pre-release software**. It is intended for evaluation, learning and feedback. Major features are still being improved, particularly complex roof junctions, large model performance, precise drawing regeneration and interchange fidelity.

Do not submit generated drawings, quantity estimates, structural or fabrication details for construction or statutory approval without independent checks and the relevant qualified professionals. Check model dimensions, view scales, material specifications and exported files. Example quantities and cost data are not supplier quotations or certified estimates.

## Feedback

Use the [issue tracker](https://github.com/oliver-858-collab/Archflow-Releases/issues) to report reproducible problems or suggest improvements:

- Include the exact release or build version, operating system, browser (for web) and any relevant error message.
- List clear reproduction steps, what happened and what you expected.
- If practical, attach a screenshot or small **synthetic, non-confidential** project that reproduces the problem.
- Remove client information, personal data, project addresses, credentials, private connection links and confidential drawings before posting.

Please do not submit security or privacy-sensitive reports publicly. Request a private contact method rather than attaching sensitive details to an issue.

## Licence and credits

Archflow is built on **Lapin**, the MIT-licensed upstream BIM project, originally copyrighted by Ciuntuc BIM Studio S.R.L. (2026). The upstream geometry kernel was originally developed in BubbleBIM Pro. Bundled components retain their applicable licence notices, which must accompany distributed software.

The public release repository is not a publication of the private Archflow development source. Nothing here restricts rights granted under the upstream MIT licence or other applicable component licences.

---

**Archflow — a focused workspace for building design, technical drawings and coordinated documentation.**
