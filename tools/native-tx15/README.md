# Headless TX-15 Companion smoke test

To test a simulator built from EdgeTX source, including the TX-15 refresh patch, use the [Linux and WSL runner](linux/README.md).

Run from the project root in 64-bit PowerShell 7 on Windows.

```powershell
pwsh -NoProfile -File tools/native-tx15/Run-NativeTx15.ps1 -Scenario Game
pwsh -NoProfile -File tools/native-tx15/Run-NativeTx15.ps1 -Scenario Cadence
```

The launcher directly loads the verified TX-15 Companion 3.0.0 simulator DLL from build `22b948b2`. It uses Qt Core and SDL's dummy drivers. It opens no visible window and sends events only to the simulated radio. PowerShell compiles the small host with `Add-Type`. The test needs no separate compiler, WinForms, network access, or Companion profile setup. If Companion is elsewhere, pass `-CompanionBin` with its `bin` directory. The launcher checks the DLL hashes before calling their version-specific C++ interfaces.

Each invocation makes a fresh RF-off virtual SD card in `.build/native-tx15/`, stages one tool, and boots the native firmware. `Game` runs the actual project source, opens it through the simulated Tools screen, verifies that SF starts a run and writes a best level of 1, and checks that the right stick moves the player. `Cadence` opens a minimal Lua tool that changes just one 8×8 rectangle per callback and saves its own callback rate. The run directory contains simulator screenshots as 480×320 BMPs and the virtual SD files.

Both scenarios sample the simulator's RGB565 framebuffer for six wall-clock seconds after the tool has started. The reported host CPU includes the simulator and sampler. Consecutive identical pixels count as one framebuffer state. These measurements characterize the installed desktop simulator. Physical TX-15 panel and CPU measurements need a radio.
