# Source-built TX-15 simulator check

Run this harness in Linux or WSL with Bash, a C++17 compiler, `pkg-config`, Qt 6 Core and SerialPort development packages, Qt's `moc`, and SDL2 development files. It uses a `QCoreApplication` and SDL's dummy audio driver. Synthetic taps, SF, and gimbal inputs go directly to the simulated TX-15. The harness opens no Windows or Linux UI and does not use a Companion profile or a connected radio.

Build EdgeTX's `libsimulator` target for the TX-15, using the same source checkout for the simulator and this harness. The [firmware experiment](../../firmware/README.md) describes the EdgeTX patch. `SOURCE` is the EdgeTX checkout, and `SIMULATOR` is the resulting `plugins/libedgetx-tx15-simulator.so` file.

```bash
bash tools/native-tx15/linux/run.sh "$SOURCE" "$SIMULATOR" game fast
bash tools/native-tx15/linux/run.sh "$SOURCE" "$SIMULATOR" game stock
bash tools/native-tx15/linux/run.sh "$SOURCE" "$SIMULATOR" lifecycle fast
bash tools/native-tx15/linux/run.sh "$SOURCE" "$SIMULATOR" cadence rf-on
```

- `game fast` runs the packaged game source, checks SF start, verifies the saved best, exercises the right stick, and measures framebuffer cadence.
- `game stock` performs the same steps with the fast-refresh opt-in removed from the isolated test copy.
- `lifecycle fast` measures an opt-in probe, exits with simulated RTN, and measures a tool with the opt-in disabled in the same session.
- `cadence fast` and `cadence stock` measure an 8×8 drawing probe with fast refresh on or off. `cadence rf-on` requests fast refresh from the same probe with an RF-enabled virtual model.

Each run creates a separate simulated SD card and 480×320 PPM captures under `.build/native-tx15-linux`. Pass a fifth argument to choose another output directory. Set `QT_MOC` if `qtpaths6` cannot locate `moc`. The harness reports distinct frames, LCD flushes, and the simulator's LVGL refresh period where the linked library exposes it. The figures describe simulator behavior. Physical panel rate needs a handset measurement.
