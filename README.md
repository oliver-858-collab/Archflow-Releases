<div align="center">

<img src="media/archflow.svg" width="88" alt="Archflow logo">

# Archflow

### From first sketch to coordinated construction information

**Architecture · Interiors · Technical documentation · 4D & 5D BIM**

[**Open Archflow 2.0**](https://archflow-20.vercel.app/) &nbsp; · &nbsp; [**2.0 release notes & runtime**](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/runtime-v2.0.0) &nbsp; · &nbsp; [**Desktop downloads**](#get-archflow) &nbsp; · &nbsp; [**Report a problem**](https://github.com/oliver-858-collab/Archflow-Releases/issues)

**Version 2.0.0** · Web and all four standalone desktop packages available · Development preview

</div>

![Archflow dining-room design study with native geometry and camera controls](media/interior-workspace.png)

*Interior design study in the Archflow 3D workspace. Actual development-build capture, not an AI-generated render.*

---

## Get Archflow

**Archflow 2.0 is now available on the web.** Its compiled runtime ZIP is published on GitHub but is not a standalone installer. Linux x64, Windows x64, macOS Intel and macOS Apple Silicon 2.0 installers have passed native application acceptance. Verified 1.5.3 installers remain available as fallbacks.

Start in your browser, or install the standalone desktop preview. The desktop packages bundle Chromium and the local WebAssembly BIM engine. Core modelling works offline without a separately installed browser, Python or development server.

| Platform | Latest download | Package size |
| :--- | :--- | ---: |
| Web (2.0.0) | [Open Archflow 2.0](https://archflow-20.vercel.app/) | No installation |
| Compiled runtime (2.0.0; not an installer) | [Release notes and ZIP](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/runtime-v2.0.0) | 31.8 MiB |
| Linux (Debian / Ubuntu / Kali, x86-64) | [Download 2.0.0 .deb](https://github.com/oliver-858-collab/Archflow-Releases/releases/download/v2.0.0-linux/Archflow-2.0.0-Offline-Preview-Linux-x64.deb) | 139 MiB |
| Windows (x64) | [Download 2.0.0 Setup .exe](https://github.com/oliver-858-collab/Archflow-Releases/releases/download/v2.0.0-windows-x64/Archflow-2.0.0-Offline-Preview-Windows-x64-Setup.exe) | 163 MiB |
| macOS (Apple silicon, M-series) | [Download 2.0.0 ARM64 .dmg](https://github.com/oliver-858-collab/Archflow-Releases/releases/download/v2.0.0-macos-apple-silicon/Archflow-2.0.0-Offline-Preview-macOS-AppleSilicon.dmg) | 200 MiB |
| macOS (Intel) | [Download 2.0.0 Intel .dmg](https://github.com/oliver-858-collab/Archflow-Releases/releases/download/v2.0.0-macos-intel/Archflow-2.0.0-Offline-Preview-macOS-Intel.dmg) | 209 MiB |

[1.5.3 web fallback](https://archflow-153-preview.vercel.app/) · **[Linux 1.5.3](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.3-linux)** · [Windows 1.5.3](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.3-windows-x64) · [macOS Apple Silicon 1.5.3](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.3-macos-apple-silicon) · [macOS Intel 1.5.3](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.3-macos-intel)

**[Linux 1.5.2 fallback](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.2-linux)** · [Windows 1.5.2](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.2-windows-x64) · [macOS Apple Silicon 1.5.2](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.2-macos-apple-silicon) · [macOS Intel 1.5.2](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.2-macos-intel) · [1.5.2 web preview](https://archflow-152-preview.vercel.app/) · [Earlier web preview](https://archflow-bim.vercel.app/)

**[Linux 1.5.1 fallback](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.1-linux)** · [Linux 1.5.0 fallback](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.0-linux) · [Linux 1.2.2 fallback](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.2.2-linux) · [Windows x64 1.5.1](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.1-windows-x64) · [macOS Apple Silicon 1.5.1](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.1-macos-apple-silicon) · [macOS Intel 1.5.1](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.1-macos-intel) · [Windows/macOS 1.2.0 fallback](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.2.0) · [Earlier 1.0 release](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.0.0)

This is the public distribution and feedback repository. The development source is maintained separately and privately.

## New in 2.0.0

- Strengthened connected building model, curved walls, intersecting hip/gable roofs, editable framing and linked documentation.
- Improved annotation controls, drawing views, sheets, schedules and model quantities.
- IFC4/IFC4.3 and DXF exchange, BCF/IDS review, model revision comparison and 4D/5D project controls.
- Shared geometry for repeated imported assets, improved note selection, keyboard and touch controls, and legacy-project compatibility.
- **Verification:** 4,811 native checks passed (one optional external corpus fixture skipped), 5,707 UI tests passed and optimized browser and synthetic-house workflows were verified. Physical 4 GB performance and complete large drawing-set publishing remain unverified. Linux x64, Windows x64, Intel Mac and Apple Silicon 2.0 native acceptance passed, including actual installed or mounted model editing, native save/overwrite and restart/reopen.

[Read the 2.0 release notes](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/runtime-v2.0.0).

## Introduced in 1.5.3

- **Offline Workflow Studio:** Open **Ask Me → Workflow studio** to enter exact parameters, choose a reusable preset and preview ordered steps. The built-in assistant uses a bounded offline command grammar; it does not need an API key or model download.
- Build reviewed one- or two-room rectangular layouts with native walls, a shared partition, slab, rooms, hosted doors/windows and schedules. A successful reviewed compound edit is one Undo step; failed validation leaves no partial edit.
- Query model counts, materials, named walls and quantities, and make scoped bulk wall-height edits. Saved presets stay in the app profile across restarts and projects; pending edits do not.
- Place images on model or paper views, set exact widths and calibrate two picked points using a known distance. Images persist in native project files and can be exported with sheets.
- All four desktop installers passed installed-app acceptance tests. [Compiled offline runtime](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/runtime-v1.5.3) has build provenance and notices; use the platform installers above for desktop operation.

## Introduced in 1.5.2

- Register multiple named asset libraries once; the desktop app remembers folders, tags and favourites across projects and restarts. Matching JPG preview thumbnails stay out of the model list.
- Register reusable image texture libraries; use standalone images to create materials with metric repeat sizes, rotation and offsets in Texture Studio.
- Faster placement of supported reference meshes through shared immutable geometry, with smooth imported surfaces and meaningful crease edges. Full-detail save/reopen and export remain supported.
- Optional local AI MCP uses one device pairing across projects. First-time project access is explicitly approved; every edit remains subject to review. Web AI connection requires an authenticated, configured compatible service.

## A workspace for the whole building

Archflow brings architectural drafting, editable building geometry, interior layouts, linked drawing views and project information together. It is designed for practical design and documentation workflows without requiring a remote modelling service.

| Workflow | What to explore |
| :--- | :--- |
| **Architecture** | Parametric walls, doors, windows, floors, levels, roof forms and building components. |
| **Free modelling** | Work planes, direct solid edits, push/pull, profiles, arrays and reusable parts. |
| **Interiors** | Furniture, cabinetry, finish zones, measured kitchen fitting, cut lists and camera views. |
| **2D documentation** | Snapping, dimensions, tags, leaders, lineweights, hatches, plans, sections and elevations. |
| **Sheets and presentation** | Paper layouts, A-series title blocks, styles, linked drawing views and PDF output. |
| **BIM and delivery** | Model quantities, IFC exchange, schedules, project programmes and cost plans. |

### Architecture & roof modelling

<table>
<tr>
<td width="50%"><img src="media/roof-model.png" alt="Native hip roof model with three glazed dormers"><br><strong>Roof geometry</strong><br>Hosted glazed dormers, roof forms and editable building elements.</td>
<td width="50%"><img src="media/roof-configurator.png" alt="Roof configurator with geometric previews and pitch controls"><br><strong>Visual roof configurator</strong><br>Compare forms and adjust pitch, overhangs and materials.</td>
</tr>
</table>

### Interiors & reusable content

<table>
<tr>
<td width="50%"><img src="media/interior-assets.jpg" alt="Archflow detailed interior furniture asset browser"><br><strong>Interior asset library</strong><br>Searchable furnishings and native component placement.</td>
<td width="50%"><img src="media/opening-library.jpg" alt="Archflow parametric window library"><br><strong>Parametric openings</strong><br>Browse types, set dimensions and place hosted doors and windows.</td>
</tr>
<tr>
<td width="50%"><img src="media/2d-asset-library.jpg" alt="2D furniture symbol library with plan and elevation representations"><br><strong>2D presentation assets</strong><br>Furniture and fixture representations for technical or presentation drawings.</td>
<td width="50%"><img src="media/title-block-study.png" alt="Example A3 landscape title-block design with a floor plan"><br><strong>Drawing sheets</strong><br>A3 presentation title-block sample with north arrow and scale bar.</td>
</tr>
</table>

### Technical and presentation drawings

![Native comparison of technical, grayscale presentation and soft-colour floor plan styles](media/plan-styles.png)

*Native test drawing output: technical, grayscale presentation and soft-colour styles.*

### 4D scheduling & 5D estimating

Connect programme and cost information to the building model. Project controls include a baseline and reporting date, critical and delayed tasks, Kenya-ready working calendars, KES estimating, and material, labour, equipment and transport breakdowns. CSV reports help review quantities and estimates.

<table>
<tr>
<td width="50%"><img src="media/project-programme.png" alt="Archflow 4D programme showing reporting date, forecast finish and task progress"><br><strong>4D · Programme</strong><br>Review task progress, forecast finish and schedule variance.</td>
<td width="50%"><img src="media/cost-plan.png" alt="Archflow 5D cost plan showing synthetic KES estimate and planned value"><br><strong>5D · Cost plan</strong><br>Review the priced model and planned versus completed budgeted value.</td>
</tr>
</table>

*Screenshots and drawing samples are from synthetic design studies and development tests. Interface details can differ slightly between builds. Cost figures are test data, not supplier quotations or certified valuations.*

## Install and start (latest verified desktop packages)

### Linux

Download the matching .deb, then run from your Downloads directory:

```bash
sudo apt install ./Archflow-2.0.0-Offline-Preview-Linux-x64.deb
archflow-desktop
```

Launch Archflow from the application menu or with `archflow-desktop`. This unique launcher avoids older development shortcuts. Linux 2.0.0 bundles Node.js 22.24.0, resolves components relative to the installed application, and needs no Codex, npm or system Node. The native file-saving permission repair is included. Normal Linux desktop libraries are still required. If upgrading from the older 1.0 Linux browser-based preview, save your projects to .af files first: 1.2 uses a separate app profile.

### Windows

Run the x64 Setup installer and follow the installation steps. Version 1.5.3 bundles the required Node.js runtime and repairs native file saving. This development build is not Authenticode-signed.

### macOS

Choose the DMG matching your processor (Apple silicon or Intel), mount it and copy Archflow into Applications. The macOS apps bundle Node.js and the verified offline runtime; macOS 13 or later is required. These development builds are not Developer ID signed or notarized; macOS Gatekeeper may block them.

For all platforms, download only from the official [release pages](https://github.com/oliver-858-collab/Archflow-Releases/releases), check the matching SHA-256 digest before installation, and keep project backups. All four 1.5.3 releases include SHA-256 checksums and build information; 1.5.1 releases also include QA screenshots. Updates are manual for now.

### First project

1. Create a blank building or a small practice project.
2. Draw walls and add openings, then explore the model in 3D.
3. Add rooms, materials, furniture, dimensions and annotations.
4. Create linked views and sheets, then examine schedules.
5. Open **Construction → Estimate → Project controls** to review the programme and cost plan.
6. Open **Ask Me → Workflow studio**, choose a workflow, configure exact inputs, review its proposed steps and apply.
7. Save the native .af file, close the app and reopen your project.

## Release verification and limitations

- 2.0.0 Linux x64, Windows x64, Intel Mac and Apple Silicon passed native package checks and actual standalone launch, reviewed two-wall authoring, OS Save As, overwrite, restart and reopen. Every one of the 784 compiled runtime files matches the released 2.0 runtime. [Linux test evidence](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v2.0.0-linux) · [Intel Mac test evidence](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v2.0.0-macos-intel) · [Windows test evidence](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v2.0.0-windows-x64) · [Apple Silicon test evidence](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v2.0.0-macos-apple-silicon). These installed-app gates supplement the 4,811 native and 5,707 UI checks on the identical engine and UI; they are not full project retests on each OS.

- Archflow 1.5.3 passed 708 native regressions, 65 focused UI tests, seven bridge/security tests, a production WASM/UI build and actual installed or mounted acceptance on Linux, Windows x64 and both Mac architectures. Tests include an exact 12-step dependent two-room workflow, one-step Undo and validation rollback, project-local queries, reusable preset restart, raster placement and two-point calibration, and native file persistence. The Linux package also passed a clean network-disabled Debian trixie normal launcher test. Browser and desktop core workflows were verified without external renderer requests; the local assistant is deterministic, not a general-purpose AI model. The rectangular workflow specifies core centreline dimensions; actual measured clear area accounts for wall thickness and finishes.
- All four 1.5.2 desktop installers passed actual installed or mounted acceptance tests on their respective platforms, including native saving and reopening, timed recovery, registered asset and texture libraries, and one-device AI pairing across two projects with reviewed edits, read-only mode and revocation. Linux additionally passed clean Debian 13 offline install and launch with the bundled runtime. The 1.5.2 web preview checksum was verified; live account-linked AI service functionality depends on authenticated configuration.
- On a synthetic 124,000-triangle reference in paired WASM tests, first placement improved from 13.67 to 9.61 seconds and repeat placement from 11.06 to 0.13 seconds; exported geometry remained intact. These are controlled engine measurements, not guaranteed user-device timings. Lower-detail generation still contributes to first-placement latency.

- All four desktop packages passed installed or mounted synthetic-project tests: local BIM engine, native wall creation, estimate, reporting date, save, application restart and reopen. The tested workflow made zero external renderer requests.
- Linux 1.2.2 passed actual installed application and modelling tests on Ubuntu and clean Debian 13, including a network-disabled launch without Node, npm, Codex or Chrome installed on the system. Native system Save As, Ctrl+S overwrite, restart and reopening via Recent Projects passed with model, estimate and reporting date preserved. [Verification evidence](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.2.2-linux).
- Linux 1.5.0 adds the local asset folder and texture folder workflows, guarded larger mesh imports and configurable autosave recovery. Clean offline Debian and Ubuntu tests passed split glTF folder import, a real one-minute recovery checkpoint, native Save As/overwrite, and reopening after moving the asset folder. [Verification evidence](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.0-linux).
- Linux 1.5.1 adds Smart Asset Display: qualifying dense furniture and mesh references simplify while navigating and regain full detail at rest. The compiled UI test used 1,000 of 11,800 triangles in motion and restored all 11,800 at rest; full-detail export, native save/reopen, and both Ubuntu and clean offline Debian installation tests passed. The UI passed 5,645 tests; the geometry engine remains 1.5.0. [Release and screenshots](https://github.com/oliver-858-collab/Archflow-Releases/releases/tag/v1.5.1-linux).
- Both macOS 1.5.1 DMGs passed installed/mounted app tests on their respective architectures, including bundled Node, real native Save As/overwrite, restart and reopen, linked KES estimates, reporting dates, timed autosave, and Smart Asset Display. Windows 1.5.1 passed the same complete installed-app test, including actual native Save As through the Windows system picker, overwrite and Recent Projects reopen.
- The 1.5.0 runtime passed **5,638 UI tests** and packaged BIM regressions. Source import and converted geometry remain memory-bounded; external mesh textures are not reconstructed by the native importer.
- The desktop app includes a bundled Electron shell and local WASM engine. It is not the native Tauri engine. Optional local MCP requires explicit initial device pairing and per-project consent. All 1.5.2 desktop installers include the required architecture-specific Node runtime; older Windows and macOS 1.2.0 packages require system Node.js 22+ for the optional integration.
- Real-world performance depends on model complexity, graphics drivers and available RAM. The 4 GB laptop target is still being evaluated.
- The web edition needs a current desktop browser with functional WebAssembly and WebGL. It is not intended for dependable mobile authoring.
- Complex roof junctions, imported model fidelity, large models and photographic rendering remain areas of active development. Rates and taxes are user inputs; 2.0 includes user-entered commitments, invoices and payments, not independent verification of actual cash or certified valuations.

Archflow is **pre-release software**. Independently check dimensions, sheet scales, quantity estimates, structural and fabrication details, and exported files before construction or statutory submission. Obtain the relevant qualified professional's review where required.

## Feedback

Help improve Archflow by [opening an issue](https://github.com/oliver-858-collab/Archflow-Releases/issues). Include the application version, operating system, steps to reproduce, what you expected and what happened. Screenshots or a minimal synthetic project are helpful.

Do not post confidential client work, personal information, credentials, project addresses or private connection links. Request a private contact method for security-sensitive reports.

## Licence and credits

Archflow is built on **Lapin**, the MIT-licensed upstream BIM project, originally copyrighted by Ciuntuc BIM Studio S.R.L. (2026). The upstream geometry kernel was originally developed in BubbleBIM Pro. Bundled components retain their applicable licence notices, which must accompany distributed software.

The public release repository is not a publication of the private Archflow development source. Nothing here restricts rights granted under the upstream MIT licence or other applicable component licences. GitHub's automatic source archives contain only this distribution repository's public files.

---

<div align="center">

**Archflow** · Building design, documentation and coordination  
[Web app (2.0)](https://archflow-20.vercel.app/) · [Desktop downloads](https://github.com/oliver-858-collab/Archflow-Releases/releases) · [Feedback](https://github.com/oliver-858-collab/Archflow-Releases/issues)

</div>


