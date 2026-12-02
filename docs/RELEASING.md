# Releasing Ultra Dot

## Public source inventory

| Paths | Contents |
| --- | --- |
| `.gitattributes`, `.gitignore` | Shell line endings and local output rules. |
| `.github/workflows/` | Read-only contribution checks for the source and package. |
| `LICENSE`, `LICENSE-MIT`, `README.md`, `CONTRIBUTING.md`, `AGENTS.md`, `CLAUDE.md` | Current license, legacy MIT notice, canonical player guide, and contributor instructions. |
| `docs/readme/`, `docs/RELEASING.md`, `docs/title-art.md` | Translated player guides, release instructions, and artwork provenance. |
| `SCRIPTS/TOOLS/Ultra Dot.lua` | Standalone game and shared cabinet game logic. |
| `SCRIPTS/UltraDot/` | Screen bitmaps, twelve synthesized cues, locale catalogs and glyph data, the font notice, and score verification. These inputs let a clean checkout package the game directly. |
| `tools/` | Build, deploy, export, recording, localization checks, test harnesses, and synthetic radio fixtures. Keep the cabinet marquee source bitmap and the separate EdgeTX firmware patch license here. |
| `docs/media/` | The compact WebP cover and the 480×320 gameplay gallery. |

The standalone installer and cabinet export carry the [Ultra Dot Free Distribution License 1.0](../LICENSE), the required creator credit, and the [historical MIT notice](../LICENSE-MIT). Keep game downloads free of charge. Verify the credit in the standalone About screen and the cabinet export. The optional EdgeTX patch carries its [upstream GPL license](../tools/firmware/COPYING). The [artwork notes](title-art.md) document the titles and marquee. The synth generator is [part of the checkout](../tools/generate-sfx.mjs).

## Build and review

From the checkout root, run the package build with PowerShell 7. For native recording prerequisites and the expected simulator build, see the [headless TX‑15 runner](../tools/native-tx15/linux/README.md) and the [firmware experiment](../tools/firmware/README.md).

```powershell
pwsh -NoProfile -File tools/package.ps1
```

The default build verifies the standalone archive, exports the cabinet directory, and records the exact packaged game. Use `-SkipReview` for an explicit package-only run. Supply `-ReviewEdgeTxSource` and `-ReviewSimulator` if the source checkout and built simulator live outside the defaults.

Keep generated outputs under the ignored `dist/` directory. Simulator working files, temporary SD cards, and intermediate captures belong under the ignored `.build/` directory. The [developer pilot export](../tools/arcade-cabinet/README.md) also stays under `.build/` when built with default settings.

## Player download and local review

- Copy `dist/Ultra-Dot-EdgeTX-v<version>.zip` to `UltraDot-EdgeTX.zip` and attach that copy as the public player download. The README uses this stable filename for direct downloads. The archive opens with `SCRIPTS/` and includes the full game license and earlier MIT notice.
- Share the [cabinet source pin](#cabinet-source-handoff) for integration. Keep generated cabinet files and archives in local build directories.
- Include `dist/review/<run>/Ultra-Dot-Playthrough.mp4` with sound in local review. The adjacent `recording.txt` identifies the game version, exact standalone archive hash, and run settings.

Check a clean checkout's visible files with `git status --short --untracked-files=all`. Inspect both the verified package contents and any selected public preview for synthetic game data only. Keep raw recorder output, radio backups, user scores, local paths, and host-specific metadata in local working files.

Review the English README, its translated editions, and the public source inventory with the maintainer before the first publication. Confirm the GitHub repository name and release tag, then check the Releases link from the public README and test a fresh download of the standalone ZIP. A physical TX-15 check should record the game and firmware versions, cold launch from stock Tools, title and results bitmap loading, right-stick movement, SF or OK, RTN, sound, and whether a score survives reopening. Report handset measurements separately from simulator results.

## Cabinet source handoff

The cabinet host pins `defygravityfpv/ultra-dot` at `public-review-v0.7.16` and verifies the exact Git tree before exporting from an isolated checkout. The expected tree is `5feef11444e62ffc7fb7d5ea1fe66a1685b1cd51`. README and contribution updates on the default branch can be reviewed independently of this source freeze.

```powershell
git rev-parse --verify 'public-review-v0.7.16^{tree}'
```

From the clean export, use PowerShell 7 to generate the cabinet with the default producer command.

```powershell
pwsh -NoProfile -NonInteractive -File tools/export-arcade.ps1
Get-FileHash -Algorithm SHA256 -LiteralPath dist/arcade-cabinet/ultra-dot/arcade.lua
```

The expected `arcade.lua` SHA-256 is `060a9266ef77ce15d341020e6381a4d5e9c9b19b9a15d83c638e8830d0f8cd3d`. The [exporter](../tools/export-arcade.ps1) uses the full tagged source tree and PowerShell 7. It assembles the [shared launcher](../SCRIPTS/TOOLS/Ultra%20Dot.lua) with the [cabinet adapters and marquee](../tools/arcade-cabinet), copies the [WAV cues](../SCRIPTS/UltraDot/sfx), and builds `LICENSE.txt` from [LICENSE](../LICENSE) and [LICENSE-MIT](../LICENSE-MIT). The host consumes `arcade.lua`, `LICENSE.txt`, and `media/` from its local `dist/arcade-cabinet/ultra-dot/` directory. Keep the [test pilot](../tools/arcade-cabinet/README.md#test-pilot) in developer tooling.

This repository remains the source of record for Ultra Dot. Version standalone releases independently of cabinet source tags.
