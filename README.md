# NS Clock

A macOS screen saver of the classic Dutch railway (NS) station clock, drawn
entirely in vector with Core Graphics.

- **Stop-to-go motion**: the second hand sweeps round in 58 seconds, waits at
  12 for the "mother clock" pulse, then the minute hand jumps — just like the
  real clocks. Smooth sweep and ticking modes are also available.
- **Options** (System Settings → Screen Saver → Options…): show or hide the NS
  blue housing, show the TN maker's mark, inverted (black face) mode.

## Build & install

Requires Xcode command-line tools. Builds a universal (Apple Silicon + Intel)
bundle for macOS 13+.

```sh
make install     # build and copy to ~/Library/Screen Savers
make preview     # run the screen saver in a normal window (⌘, for Options)
make snapshots   # render PNG previews into build/
make uninstall
```

All geometry and colours live in `Sources/ClockRenderer.swift`.
