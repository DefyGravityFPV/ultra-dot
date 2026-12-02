<details>
<summary>🌐 Languages · <strong>English</strong></summary>

<p>
  <strong>English</strong> · <a href="docs/readme/README.es.md">Español</a> · <a href="docs/readme/README.fr.md">Français</a> · <a href="docs/readme/README.de.md">Deutsch</a> · <a href="docs/readme/README.pt-BR.md">Português (Brasil)</a> · <a href="docs/readme/README.it.md">Italiano</a> · <a href="docs/readme/README.nl.md">Nederlands</a> · <a href="docs/readme/README.pl.md">Polski</a> · <a href="docs/readme/README.ru.md">Русский</a> · <a href="docs/readme/README.uk.md">Українська</a> · <a href="docs/readme/README.zh-CN.md">简体中文</a> · <a href="docs/readme/README.zh-TW.md">繁體中文</a> · <a href="docs/readme/README.ja.md">日本語</a> · <a href="docs/readme/README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Download the EdgeTX ZIP</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">All releases</a></p>

<p align="center">A free arcade game for EdgeTX.</p>

<p align="center"><a href="#install">Install &amp; play</a> · <a href="#supported-radios">Supported radios</a> · <a href="#screenshots">Screenshots</a> · <a href="#build-and-contribute">Contribute</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">More games</a></p>

<p align="center"><img src="docs/media/ultra-dot-cover.webp" alt="Ultra Dot cover art with the spherical spacecraft facing an alien fleet" width="840"></p>

## Screenshots

<table>
  <tr>
    <td><img src="docs/media/ultra-dot-tx15-dead-horizon.png" alt="Dead Horizon’s black core and accretion ring" width="360"></td>
    <td><img src="docs/media/ultra-dot-tx15-gameplay.png" alt="Ultra Dot arena with the player and incoming hazards" width="360"></td>
  </tr>
  <tr>
    <td><img src="docs/media/ultra-dot-tx15-three-body.png" alt="Three teal alien ships flying in formation" width="360"></td>
    <td><img src="docs/media/ultra-dot-tx15-results.png" alt="Ultra Dot results screen showing the final level and personal best" width="360"></td>
  </tr>
</table>

<sub>Captured in the TX-15 simulator.</sub>

## Play on stock EdgeTX

The color-screen EdgeTX radios listed below use STM32H7 processors and run Ultra Dot on stock firmware.

### Supported radios

| Brand | Models | Minimum EdgeTX |
| --- | --- | --- |
| RadioMaster | TX-15 / MAX, TX16S MK3 / MAX, GX15 / MAX | 2.12.3 |
| RadioMaster | GX10 / MAX | 2.12.6 |
| Jumper | T15 Pro, T22 | 2.12.3 |
| Jumper | T15-H7, T18-H7 | 2.12.5 |
| FlySky | PA01, ST16 | 2.12.3 |
| HelloRadioSky | V12 | 2.12.3 |
| HelloRadioSky | V15 | 2.12.5 |
| iFlight | Commando 14 | 2.12.3 |
| Senduwing | H17 | 2.12.5 |

[EdgeTX update guide](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Install

1. [Download the EdgeTX ZIP](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) or [build it from source](CONTRIBUTING.md#build-and-check-a-package). Extract it to the root of your radio’s storage.
2. Choose an RF-off game model or set **Internal RF** and **External RF** to **Off** in **Model Setup**. Ultra Dot checks both modules at launch and during play. If the RF warning appears, set both to **Off** and reopen the game. [Shared EdgeTX setup](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)
3. Open **SYS → Tools → Ultra Dot**. Open the **Apps** tab first if present. Press **OK** to start, or use the action switch shown on the title screen.

Move with the right stick. **RTN** exits. The game follows your EdgeTX menu language when it is supported and uses English otherwise. [Score recovery](CONTRIBUTING.md#recover-a-saved-best-level)

## Build and contribute

[Contributor guide](CONTRIBUTING.md) · [Try your first change](CONTRIBUTING.md#make-your-first-shared-change) · [Share a playtest report](https://github.com/DefyGravityFPV/ultra-dot/issues)

## License

[Ultra Dot Free Distribution License 1.0](LICENSE) · [Earlier MIT notice](LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
