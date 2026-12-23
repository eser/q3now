# Wired font sources

The visual tests and atlas generators read the original fonts here.
Keep source licenses with their font families.

Run these targets from the repository root.

- `make build-fonts` uses FontForge and the bundled MSDF generator to
  build nine text atlases. Enter Sansman weight variants go in `build/fonts/`.
- `make wui-icons-atlas` uses Python with fontTools to turn the SVGs in
  `wui-icons/` into an intermediate TTF and character list in `build/fonts/`.
  Set `FONT_PYTHON` to select a Python interpreter.

Only the PNG and JSON pairs in `assets/runtime/fonts/` ship. Use
`FONT_OUT=build/atlas-check` to compare a rebuild without replacing them.
