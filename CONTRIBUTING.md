# Build, remix, and contribute

[Ultra Dot](README.md) is a Lua game for color-screen EdgeTX radios with STM32H7 processors. It shares one gameplay source between the standalone radio tool and the Arcade Cabinet Integration. The current game and assets ship under the [Ultra Dot Free Distribution License 1.0](LICENSE). The [earlier MIT notice](LICENSE-MIT) remains with the project. The separate TX-15 firmware patch uses the [upstream GNU GPL](tools/firmware/COPYING).

Ultra Dot was created by DefyGravityFPV / Variable Gravity.

## Start a branch

From a clean checkout, update `main` by fast-forwarding from the remote and branch from that revision.

```sh
git status --short --branch
git fetch --prune origin
git switch main
git merge --ff-only origin/main
git switch -c codex/interceptor-stagger
```

If you use a fork, fetch and fast-forward from `upstream/main` after adding the project's repository as `upstream`. Push your contribution branch to your fork's `origin`.

## Run the headless checks

Open the source checkout in a terminal and run the examples from its root. Install Lua 5.3 and PowerShell 7 for the checks and packaging commands. If your interpreter is named `lua`, verify it reports 5.3 or 5.4 with `lua -v` and substitute that command.

```sh
lua5.3 tools/headless.lua test
```

The tests cover the RF and hardware gates, stick mapping, enemy abilities, pickups, score recovery, and game timing with 20, 30, 40, and 60 callbacks per second. `lua5.3 tools/headless.lua bench` counts rendering calls and measures desktop Lua workload. `lua5.3 tools/headless.lua memory` measures Lua heap in the test harness. Both report host-side measurements.

## Build and check a package

The pull-request check and local package check run the same script. It checks the README translations, packages both targets with `-SkipReview`, runs the Cabinet API v1 smoke test, and verifies the installer in an isolated SD directory. The headless standalone suite then exercises the installed launcher after matching it to the ZIP.

```powershell
pwsh -NoProfile -File tools/check-contribution.ps1
```

Pass `-LuaPath lua` or an executable path to select a Lua 5.3 or 5.4 interpreter with a different name. The check prints a fresh `.build/contribution-check/<run>/` folder with the verified ZIP and cabinet under `dist/`, the extracted standalone package under `package/`, and the disposable simulator card with an RF-off test model under `sd/`. It needs no connected radio or simulator. The installer verifies the whole payload, including both license notices.

The [cabinet source handoff](docs/RELEASING.md#cabinet-source-handoff) lists the Git pin and exporter. For local host testing, use the complete `dist/arcade-cabinet/ultra-dot/` export, including `media/` and `LICENSE.txt`. The cabinet host manages lifecycle and records. Ultra Dot reports the survival level as both score and level.

For automated cabinet play, [export and check a developer pilot](tools/arcade-cabinet/README.md) against the exact cabinet build.

To build just the cabinet export and check it, run these commands from the checkout root.

```powershell
pwsh -NoProfile -File tools/export-arcade.ps1
lua5.3 tools/arcade-cabinet/smoke.lua
```

The default output is `dist/arcade-cabinet/ultra-dot/`. The standalone ZIP from the package command contains the launcher directly at `SCRIPTS/TOOLS/Ultra Dot.lua`. Extract the ZIP to another empty directory to inspect what a player installs.

On a simulator or radio with an RF-off model, open **SYS → Tools → Ultra Dot**. Hold **OK** to open About and press **RTN** to return to the title. Press **SF** or **OK**, move with the right stick, let the level advance, and exit with **RTN**. Reopen the game to check that the best level was saved. The standalone launcher checks the model’s firmware requirement at startup and both RF modules at startup and during play. If you see an RF hold, exit with **RTN**, choose an RF-off model or set both modules to **Off** in **Model Setup**, then reopen. The cabinet host handles RF and firmware for its own launcher.

On Windows, to install and eject a connected radio from the checkout, substitute its storage drive letter for `X:`.

```powershell
& '.\tools\install-edgetx.cmd' -SdRoot 'X:'
```

The launcher uses built-in Windows PowerShell. Both `tools/install-edgetx.cmd` and `tools/deploy.ps1` eject a Windows radio drive after verification. Pass `-NoEject` to keep it mounted while installing more games. Simulator folders stay available after installation. Add `-WhatIf` to check the target before writing. If a safe-removal request is vetoed, close apps and terminals using the radio drive and repeat the installer. It verifies matching files before retrying eject.

## Recover a saved best level

If **Save Hold** appears, press **RTN** and reopen Ultra Dot. The game will use an authenticated backup if it can verify one. If the screen offers a fresh start, hold **OK** to open the confirmation, release it, then hold **OK** again. This resets the saved best level and keeps the rejected files on the SD card. Reopen to play.

For manual recovery, keep the matching `UltraDot-best.key` and the two `UltraDot-best-*.dat` files from `SCRIPTS/` together when backing up your own radio. Scores from older versions need a fresh start if no authenticated backup can be verified. Verification protects local scores with the key stored on your SD card.

## Record and review a build

A standard package build records the exact ZIP in a headless TX-15 simulator with game audio. Prepare a source-built TX-15 simulator on Linux or WSL. The recorder needs Bash, a C++17 compiler, Qt 6 and SDL2 development files, Python 3, and FFmpeg with H.264 and AAC support. [Simulator setup](tools/native-tx15/linux/README.md)

```powershell
pwsh -NoProfile -File tools/package.ps1
```

By default the build uses the EdgeTX 2.12.6 source and simulator paths under `.build/` documented in the [simulator build commands](tools/firmware/README.md#build-the-tx-15-experiment). Pass `-ReviewEdgeTxSource` and `-ReviewSimulator` for a checkout and library at other paths. On Windows the recorder runs in WSL and leaves the Windows desktop free.

Each run starts at the title, presses SF, and records a constrained virtual pilot at stock 20 Hz cadence until game over or the time limit of 300 seconds. The default seed is 7067. Use `-ReviewSeed` and `-ReviewSeconds` to change these values. Use `-ReviewMenuLanguage cn` or `-ReviewMenuLanguage tw` to record the game with Simplified or Traditional Chinese selected in the simulator’s radio settings. The build prints a unique review folder under `dist/review/` with `Ultra-Dot-Playthrough.mp4` and `recording.txt`. The summary records the ZIP hash, pilot settings, radio menu language, final level, and stop reason. The final level is a result for that pilot and seed.

For timing and input verification, use the [native Linux or WSL harness](tools/native-tx15/linux/README.md) or the [Windows Companion smoke test](tools/native-tx15/README.md). Inspect recorded gameplay during changes to enemy timing, warnings, or motion. Use a physical transmitter to check the display, controls, sound, and storage behavior on the handset. [Release preparation](docs/RELEASING.md)

## Where to edit

| Change | Source |
| --- | --- |
| Controls, survival progression, enemies, rendering, and records | [SCRIPTS/TOOLS/Ultra Dot.lua](SCRIPTS/TOOLS/Ultra%20Dot.lua) |
| Synth effects | [tools/generate-sfx.mjs](tools/generate-sfx.mjs) |
| Title and cabinet art | [docs/title-art.md](docs/title-art.md) |
| Cabinet rendering and session adapter | [tools/arcade-cabinet](tools/arcade-cabinet) |
| Headless Lua tests and virtual pilot | [tools/headless.lua](tools/headless.lua) and [tools/playthrough](tools/playthrough) |

Keep repository paths portable. Use arguments or environment tools on PATH for local executables and simulator files. Preserve the right-gimbal controls, the RF-off requirement, and both standalone score files. Generated packages, SD fixtures produced by tests, and recordings belong under `.build/` or `dist/`.

For audio work, use Node.js to check the WAVs or render a fresh set and demo.

```sh
node tools/generate-sfx.mjs --check
node tools/generate-sfx.mjs
```

The title, results, and RF hold screens use opaque 240×160 BMP masters. Regenerate the checked-in bands with `pwsh -NoProfile -File tools/make-screen-bands.ps1` after editing a master. Each screen starts with built-in drawing, then decodes, paints, and releases one band at a time. Test the completed image and a missing-band fallback with a disposable SD folder.

## Make your first shared change

Add a long stagger to late interceptor volleys. In `volley()` in [the Lua launcher](SCRIPTS/TOOLS/Ultra%20Dot.lua), set the launch spacing after the `shots` calculation.

```lua
local spacing = game.level >= 12 and 36 or volleySpacing
```

In the same function, change the `spawn(GATE, ...)` delay to `volleyWarning + i * spacing`. From level 12, the same three interceptors launch 360 ms apart instead of 280 ms at normal speed. Each still gives a 400 ms warning and passes near the pilot's sampled position. Earlier waves, sector timing, extra-life milestones, and score rules stay intact.

1. Run `pwsh -NoProfile -File tools/check-contribution.ps1` and note its output directory. The package copies the shared Lua to `SCRIPTS/TOOLS/Ultra Dot.lua` in the standalone ZIP and rebuilds the cabinet `arcade.lua` from that same source.
2. Open the run's `sd/` in a simulator with its supplied RF-off test model. Start **SYS → Tools → Ultra Dot** with **SF** or **OK**. Play until a scheduled volley at level 12. Look for the violet warnings and the wider gaps between launches from separate edges. Use the same card for a retry, or rerun the check to get fresh scores.
3. Load the run's `dist/arcade-cabinet/ultra-dot/` into a test cabinet host and start a session with disposable scores. Check the same volley spacing at level 12. The automated cabinet smoke opens `arcade.lua`, creates a session, and steps and draws it through the host API. It verifies the entry point and controls. The played wave demonstrates the timing change.

For a focused regression check, extend `testStaggeredWave` in [the headless suite](tools/headless.lua). Keep its level-8 delays of `40, 68, 96` ticks and add the level-12 delays of `40, 76, 112` ticks. This exercises the actual volley scheduler without waiting through eleven sectors.

The check directories stay local. For the example branch, stage the source file explicitly, inspect the staged diff, and then push your branch and open a pull request.

```sh
git add -- 'SCRIPTS/TOOLS/Ultra Dot.lua' tools/headless.lua
git diff --cached --check
git diff --cached
git status --short
git commit -m 'Stagger late interceptor launches'
git push --set-upstream origin codex/interceptor-stagger
gh pr create --base main --head codex/interceptor-stagger --title 'Stagger late interceptor launches' --body 'Widened the gaps from level 12 and verified both package entry points.'
```

You can also open the pull request in GitHub. From a fork, select the project repository's `main` as the base and your fork's branch as the head. Describe the user-visible change and the checks you ran. Use the normal build and include its audio review video when handing off gameplay or visual changes for review.

## Work with Codex or Claude Code

Open the checkout in Codex or start Claude Code at the repository root. Both use the shared [AGENTS.md](AGENTS.md). For a first change, try this prompt.

```text
Read CONTRIBUTING.md and follow Make your first shared change. Add the
level-12 interceptor stagger, verify both package entry points, and keep
sector timing and scoring intact. Run the normal package build and report
the path to the audio gameplay review.
```

## Translate the README

[README.md](README.md) is the English source. Keep the [translated editions](docs/readme/) together. Keep shared assets at the same repository-relative paths and update links to match translated headings. Use each language's own name in the language switcher.

After comparing a translation with English, run the first command below and update its first-line marker to `<!-- Source README.md SHA256: <hash> -->` using the printed hash. Run the second command to verify all translations. When adding an edition, update the list in the checker and link it from each edition’s language switcher.

```powershell
./tools/check-readme-translations.ps1 -SourceHash
./tools/check-readme-translations.ps1 -Strict
```

## Translate the game

Ultra Dot reads EdgeTX’s **Text language** at launch. The radio’s voice language has its own setting. The standalone supports English, Simplified Chinese, Traditional Chinese, Japanese, Korean, Brazilian Portuguese, Spanish, French, German, Italian, Dutch, Polish, Russian, Ukrainian, Czech, Danish, Finnish, Hungarian, Slovak, and Swedish. English is built into the launcher and is also used when the selected language files are missing. The built-in incompatible-firmware warning is in English because it runs before reading from the SD card.

Edit the corresponding [locale catalog](SCRIPTS/UltraDot/locales). Keep the English keys and the number and type of format placeholders. Check the 480×320 and 320×240 layouts, especially the start and retry buttons and the RF and score recovery instructions. For Chinese, Japanese, Korean, Russian, and Ukrainian edits, regenerate the two glyph sizes from the font sources and tool versions recorded in the [font notice](SCRIPTS/UltraDot/locales/FONT-NOTICE.txt). This step needs Pillow with libraqm. The normal build packages the checked-in masks and needs no font download.

Run the [package check](#build-and-check-a-package) for catalog parity, glyph coverage, and the launch and fallback tests. Use the [headless review](#record-and-review-a-build) to see the translated interface in the game.
