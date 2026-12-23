# Rebuilding Wired fonts

Run from the repository root. Wired and q3now package the same ten PNG/JSON
pairs at VFS path `fonts/`. Only the source fonts, licenses, SVGs, character
lists, outline corrections and verification hashes belong in Git.

## One-time setup

Use a C++17 host compiler (Clang or GCC), Make, Ninja, CMake, FreeType,
libpng, FontForge with Python scripting, and Python 3.10+ with fontTools.
FontForge runs its own interpreter. The Python selected by `FONT_PYTHON`
runs the other scripts. Initialize the pinned generator and its dependencies.

```sh
git submodule update --init --recursive tools/msdf-atlas-gen

# macOS with Xcode command line tools and Homebrew
brew install cmake ninja fontforge freetype libpng
python3 -m pip install --target build/font-tools-deps fonttools==4.69.1

# Alternatively, on Debian Trixie with system Python
sudo apt-get install build-essential cmake ninja-build fontforge-nox python3-fonttools libfreetype-dev libpng-dev
```

After deleting build/ reinstall any dependencies placed there. To keep
them elsewhere, install fontTools in a virtual environment and pass
`FONT_PYTHON=/path/to/venv/bin/python` to Make. On Debian use
`FONT_PYTHON=/usr/bin/python3` if another Python shadows the system one.

## Generate and verify

```sh
make -j4 check-fonts
make check-app-packages
```

The first target builds the host generator and checks all 20 files against
`reference.json`. The second needs the regular package toolchain including
wasi-sdk. It checks both archives against the generated files.
`make build-wired-fonts` generates the full set without checking hashes.
`make wui-icons-atlas` generates just the icon pair. Packaging runs missing
or outdated steps automatically. Use `make -B check-fonts` after changing
host tools. Use `FONT_OUT=build/atlas-check` for a second output directory.
Both builds share intermediates in `build/fonts/`, so run them sequentially.

For cross compilation, generate and verify once on the host. Copy the
20 files in `build/generated/fonts/` to that path on the target builder.
Run `make FONT_PREBUILT=1 check-fonts` there, then pass `FONT_PREBUILT=1`
to the package or release command. This skips the host toolchain and still
requires every file. Keep the hidden completion stamps out of archives.

## Why the recipe matters

The bundled MSDF generator uses C++17 and `-ffp-contract=off`. Fused
multiply-add changed edge distances and glyph metrics on Apple Silicon.
PNG compression and JSON formatting can also vary between hosts.
`verify.py` hashes decoded pixels including dimensions and channel count,
and JSON values with sorted object keys. A missing or extra pair fails.

FontForge's changeWeight can rotate a contour or round a point differently
on ARM64 and x86-64. Even a different starting point can change MSDF edge
colouring. Regular, medium and italic Sansman use generated lighter weights.
Bold and bold italic use the original fonts directly. Inspect
`build/fonts/sansman-*.log` for FontForge diagnostics. Some releases log
spline warnings on these sources even when the reference check passes.

`normalize_sansman.py` edits intermediate TTFs only. Each rule in
`assets/_sources/fonts/enter-sansman/contours.json` identifies a style,
Unicode code point, zero-based contour and digest of the input points.
It rotates left, then applies [position, count to remove, replacement points]
edits in descending order. Unknown contours pass through unchanged.

### Recreating the corrections

Capture raw weights before normalization on each host. Run this block in
separate working trees or use a different output directory per host.

```sh
src=assets/_sources/fonts/enter-sansman
out=build/raw-weights
mkdir -p "$out"
weight() { fontforge -lang=py -script tools/msdf/font-weight-transform.py "$src/$1.ttf" "$out/sansman-$2.ttf" "$3"; }
weight entsans regular -50
weight entsans medium -25
weight entsani italic -50
```

The reference was Debian Trixie x86-64 FontForge 20230101, which reproduced
the original atlases. The two variants were Debian Trixie ARM64 with the
same release and macOS ARM64 with Homebrew FontForge 20251009. Collect
their raw directories under build/ with the names below. Additional raw
directories can be appended when supporting another FontForge version.

```sh
PYTHONPATH=build/font-tools-deps python3 -B tools/msdf/derive_contours.py \
  build/raw-x86 build/raw-mac build/raw-arm > build/contours.json
diff -u assets/_sources/fonts/enter-sansman/contours.json build/contours.json
```

Review differences before updating the rules. Rerun `make -B check-fonts`
on each host. For an intentional design change, inspect the rendered glyphs
and metrics first. Generate candidate hashes with
`python3 -B tools/msdf/verify.py build/generated/fonts --print-reference > build/reference.json`.
Review the diff and update `tools/msdf/reference.json` with the approved
set. Never refresh hashes just to silence a failed comparison.
