# Arcade Cabinet Integration

## Show credits in a cabinet host

The cabinet export includes the current license, earlier MIT notice, and original-game credit in `LICENSE.txt`. A host can show the credit text using the two lines in `module.credits`, or offer an About or Credits action that calls `module.drawCredits(host)`. That renderer uses the Cabinet API v1 `fill`, `text`, and `measure` functions. It paints a complete screen without opening or advancing a gameplay session. The host owns the action to open and close it.

## Test pilot

The developer pilot drives the live Ultra Dot cabinet through the same controls as a player. It uses the existing [limited-information policy](../playthrough/human-pilot.lua) with 320 ms of visual delay, a 120 ms center-to-full stick movement, and samples rounded to 1/16 of stick travel at 20 Hz. The cabinet holds each sample over three 60 Hz simulation steps. A bomb press is sent only on the first step.

## Export a pilot for a cabinet build

From the checkout root, use PowerShell 7 to export the playable cabinet and then its test pilot.

```powershell
./tools/export-arcade.ps1
./tools/arcade-cabinet/export-pilot.ps1
```

Pass `-ArcadePath` to use a different cabinet build. The script snapshots the exact `arcade.lua` bytes and prints a path to the self-contained `test/pilot.lua` under `.build/arcade-pilot/<sha256>/ultra-dot/`. Use the original cabinet export for artwork and audio when recording with a host.

The pilot declares the cabinet SHA-256 and Cabinet API v1 metadata. The test host loads the matching Lua source and supplies the live run to `pilot.new(run, seed)`. The returned function supplies controls for each input sample. The host owns stepping, drawing, and records. Load the cabinet from source with standard Lua 5.3 and the debug library available to the developer pilot. Its adapter uses the running cabinet's named game upvalue to observe the cues used by the policy.

## Check the pilot

Replace the path below with the absolute or checkout-relative path printed by the exporter.

```sh
lua5.3 tools/arcade-cabinet/pilot-smoke.lua '<path to test/pilot.lua>'
lua5.3 tools/arcade-cabinet/pilot-smoke.lua '<path to test/pilot.lua>' 48
```

The representative run uses seed 1013, a 90-second limit, and a goal of entering level 7 after 66 seconds. The optional seed count adds runs at regular seed intervals and reports how many qualify. Each run steps the exported game through Cabinet API v1 and delivers an ordinary action edge when the pilot presses the bomb button.
