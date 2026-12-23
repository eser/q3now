# Wired font sources

The visual tests and atlas generators read the original fonts here.
Keep source licenses with their font families.

Run `make check-fonts` from the repository root to generate and verify
nine text atlases and one icon atlas. Packages copy the PNG/JSON pairs
from `build/generated/fonts/`. Intermediate TTFs stay in `build/fonts/`.
See [the reproduction guide](../../../tools/msdf/README.md) for host
dependencies, Sansman contour corrections and cross builds.
