# Original Wugang · local release engineering

Three native **release** exports: Linux x86_64 and Windows x86_64 (each an executable + adjacent PCK), and an **unsigned, not notarized** macOS Universal 2 app in a ZIP. Windows uses the stock, unsigned GUI executable resources; the game itself still uses its configured icon at runtime. These are private build/QA artifacts, not a publication or final release. macOS format checks do not replace launching on real Macs. In particular, Gatekeeper can block downloaded unsigned software; do not disable system protections to treat an unsigned archive as a public release.

## Build from a specific commit

Requirements: Git, Python 3.11+, the official **Godot 4.8 standard editor** (version `4.8.stable.official.6b1d9928d`), and [its standard export templates](https://godotengine.org/download/archive/4.8-stable/). No global template installation, network access during the build, signing keys or cloud build account are required. Download `Godot_v4.8-stable_export_templates.tpz` and `SHA512-SUMS.txt` from the [official release](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable). Before executing templates, compare the whole archive with the published SHA-512; the builder enforces the pinned hash again.

From the repository, with the builder and selected source at the same reviewed commit:

```sh
python3 packaging/build.py --revision HEAD --templates /path/to/Godot_v4.8-stable_export_templates.tpz --out artifacts/local-release
python3 packaging/audit.py artifacts/local-release --run-linux
```

Use a fresh output directory each time. The builder reads the committed Git tree, not edits or files in other checkouts; allowlisted runtime modules and resource types are copied to a fresh project. Shell scenes loaded from path strings are included. Tests, render capture tools, raw authoring scripts, VCS data, previous builds and user saves are omitted. The source-stage manifest and provenance in `audit.json` are QA material outside all three ZIPs. Publicly readable engine and font notices are included in each ZIP.

The staging build preserves authored text scenes. Stock Godot 4.8 also creates fresh editor node IDs while importing GLB assets. A narrowly scoped build-only Godot tool assigns stable IDs to the current static two-node courier head in the **disposable import cache**, then reopens it and compares transforms, vertex/index/normal/color attributes, surface count and material settings. It fails if the hierarchy or assumptions change. No archive bytes, product source, mesh generation parameters, hand-authored colors or animations are patched. ZIP metadata is normalized after Godot export; the stock templates are unchanged. Compare archives from two clean builds with `sha256sum` or `cmp` on the same machine/toolchain. No claim of identical outputs across arbitrary OSes, Python/zlib or Godot versions.

## Independent checks

`packaging/audit.py` reparses all three archives and refuses missing notices, unsafe/duplicate paths, unexpected app bundle contents, unsuitable native architectures or unexpected PCK data. It checks the actual ELF header, both Mach-O slice headers and the Windows PE32+ GUI subsystem and executable entry section, executable bits, bundle ID/plist, ZIP CRCs, PCK directory/digests and required scene references. The three current presets are expected to export identical game data. For `--run-linux` it extracts only executable + PCK, in an isolated temporary home unrelated to the checkout, and runs **that binary** at title and after entering the harbor. For a real rendering smoke test, run with `--private-display` inside a private authorized X11 display instead: GL Compatibility, 640×360, 24 frames, dummy audio. This is a startup test, not a player journey, frame-rate target or hardware acceptance. Windows and macOS still require execution on their native platforms. Keep Wugang.exe and Wugang.pck together after extracting the Windows ZIP.

Godot background: [exporting for Windows](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_windows.html), [exporting projects](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html), [macOS export/signing](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html). The checked-in Godot MIT and third-party notices come from [LICENSE.txt](https://github.com/godotengine/godot/blob/4.8-stable/LICENSE.txt) and [COPYRIGHT.txt](https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt).

### Read back the shipped Linux title and pause screen

For internal QA only, run `bash packaging/capture_linux.sh RELEASE_DIR NEW_CAPTURE_DIR` inside the authorized, dedicated loopback X11 test display. It requires Python, Xlib/XTest, `xwininfo` and `unzip`. This tests the **extracted release executable** using [Godot's exported Movie Maker mode](https://docs.godotengine.org/en/4.8/tutorials/animation/creating_movies.html), not an editor build, source test, X11 screenshot or the title-bypass switch. It sends Enter and Escape to the game's capture window only, records three real viewport frames, and isolates saves in temporary storage. Inspect that the title says 進入霧港, the gameplay frame shows the field log without the menu veil, and the pause frame says 繼續探索 without the field log. Source journey, hardware and other-platform tests remain separate.
