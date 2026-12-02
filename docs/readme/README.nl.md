<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Talen · <strong>Nederlands</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <strong>Nederlands</strong> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Download het EdgeTX-ZIP-bestand</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Alle releases</a></p>

<p align="center">Een gratis arcadespel voor EdgeTX.</p>

<p align="center"><a href="#installatie">Installeren en spelen</a> · <a href="#ondersteunde-zenders">Ondersteunde zenders</a> · <a href="#schermafbeeldingen">Schermafbeeldingen</a> · <a href="#bouwen-en-bijdragen">Bijdragen</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Meer spellen</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Omslag van Ultra Dot met het bolvormige ruimteschip tegenover een buitenaardse vloot" width="840"></p>

## Schermafbeeldingen

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="De donkere kern en de accretiering van Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="De arena van Ultra Dot met het schip van de speler en naderende gevaren" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Drie turkooizen buitenaardse schepen vliegen in formatie" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Resultatenscherm van Ultra Dot met het bereikte level en het persoonlijk record" width="360"></td>
  </tr>
</table>

<sub>Vastgelegd in de TX-15-simulator.</sub>

## Spelen op standaard EdgeTX

Ultra Dot draait met standaard EdgeTX op de onderstaande STM32H7-zenders met kleurenscherm.

### Ondersteunde zenders

| Merk | Modellen | Minimale EdgeTX-versie |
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

[Handleiding voor het bijwerken van EdgeTX](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Installatie

1. [Download het EdgeTX-ZIP-bestand](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) of [bouw het pakket vanuit de broncode](../../CONTRIBUTING.md#build-and-check-a-package). Pak het ZIP-bestand uit in de hoofdmap van de opslag van je zender.
2. Kies een spelmodel met uitgeschakelde RF-modules of stel **Internal RF** en **External RF** in **Model Setup** in op **Off**. Ultra Dot controleert beide modules bij het starten en tijdens het spelen. Als de RF-waarschuwing verschijnt, zet je beide op **Off** en open je het spel opnieuw. [Gedeelde EdgeTX-instellingen](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.nl.md)
3. Open **SYS → Tools → Ultra Dot**. Open zo nodig eerst het tabblad **Apps**. Druk op **OK** om te beginnen of gebruik de schakelaar die op het titelscherm staat.

Beweeg het schip met de rechterstick. Met **RTN** sluit je het spel af. Het spel volgt de menutaal van EdgeTX als die wordt ondersteund. Anders gebruikt het Engels. [Persoonlijk record herstellen](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Bouwen en bijdragen

[Bijdragegids](../../CONTRIBUTING.md) · [Probeer je eerste wijziging](../../CONTRIBUTING.md#make-your-first-shared-change) · [Deel je ervaringen na een speelsessie](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Licentie

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Eerdere MIT-licentievermelding](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
