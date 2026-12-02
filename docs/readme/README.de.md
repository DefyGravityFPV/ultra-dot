<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Sprachen · <strong>Deutsch</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <strong>Deutsch</strong> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Lade die EdgeTX-ZIP herunter</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Alle Versionen</a></p>

<p align="center">Ein kostenloses Arcade-Spiel für EdgeTX.</p>

<p align="center"><a href="#installation">Installieren und spielen</a> · <a href="#unterstützte-sender">Unterstützte Sender</a> · <a href="#screenshots">Screenshots</a> · <a href="#selbst-bauen-und-mitwirken">Mitwirken</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Weitere Spiele</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Ultra-Dot-Titelbild mit einem kugelförmigen Raumschiff vor einer außerirdischen Flotte" width="840"></p>

## Screenshots

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Der dunkle Kern und der Akkretionsring von Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Die Arena von Ultra Dot mit dem Spielerschiff und herannahenden Gefahren" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Drei türkise außerirdische Schiffe fliegen in Formation" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Ergebnisbildschirm von Ultra Dot mit erreichtem Level und persönlicher Bestleistung" width="360"></td>
  </tr>
</table>

<sub>Aufnahmen aus dem TX-15-Simulator.</sub>

## Mit unverändertem EdgeTX spielen

Ultra Dot läuft mit unverändertem EdgeTX auf den unten aufgeführten STM32H7-Sendern mit Farbdisplay.

### Unterstützte Sender

| Hersteller | Modelle | EdgeTX-Mindestversion |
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

[Anleitung zum EdgeTX-Update](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Installation

1. [Lade die EdgeTX-ZIP herunter](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) oder [baue sie aus dem Quellcode](../../CONTRIBUTING.md#build-and-check-a-package). Entpacke das Archiv in das Stammverzeichnis des Senderspeichers.
2. Wähle ein Spielmodell mit deaktivierten HF-Modulen oder stelle **Internal RF** und **External RF** in **Model Setup** auf **Off**. Ultra Dot überprüft beide Module beim Start und während des Spiels. Wenn die HF-Warnung erscheint, stelle beide Module auf **Off** und öffne das Spiel erneut. [Gemeinsame EdgeTX-Einrichtung](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.de.md)
3. Öffne **SYS → Tools → Ultra Dot**. Wenn es den Reiter **Apps** gibt, öffne ihn zuerst. Drücke zum Starten **OK** oder betätige den auf dem Titelbildschirm angezeigten Schalter.

Steuere das Schiff mit dem rechten Knüppel. Mit **RTN** beendest du das Spiel. Das Spiel übernimmt die Menüsprache von EdgeTX, sofern sie unterstützt wird. Andernfalls verwendet es Englisch. [Bestleistung wiederherstellen](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Selbst bauen und mitwirken

[Leitfaden für Mitwirkende](../../CONTRIBUTING.md) · [Probiere deine erste Änderung aus](../../CONTRIBUTING.md#make-your-first-shared-change) · [Berichte von deinem Spieltest](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Lizenz

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Früherer MIT-Lizenzhinweis](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
