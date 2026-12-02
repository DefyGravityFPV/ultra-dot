<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Langues · <strong>Français</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <strong>Français</strong> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Téléchargez le ZIP pour EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Toutes les versions</a></p>

<p align="center">Un jeu d’arcade gratuit pour EdgeTX.</p>

<p align="center"><a href="#installation">Installer et jouer</a> · <a href="#radiocommandes-compatibles">Radiocommandes compatibles</a> · <a href="#captures-décran">Captures d’écran</a> · <a href="#compiler-et-contribuer">Contribuer</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Plus de jeux</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Illustration d’Ultra Dot avec le vaisseau sphérique face à une flotte extraterrestre" width="840"></p>

## Captures d’écran

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Noyau sombre et anneau d’accrétion de Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Arène d’Ultra Dot avec le vaisseau du joueur et plusieurs obstacles" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Trois vaisseaux extraterrestres turquoise en formation" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Écran de résultats d’Ultra Dot avec le niveau atteint et le record personnel" width="360"></td>
  </tr>
</table>

<sub>Images capturées dans le simulateur TX-15.</sub>

## Jouer avec EdgeTX standard

Ultra Dot fonctionne avec la version standard d’EdgeTX sur les radiocommandes STM32H7 à écran couleur ci-dessous.

### Radiocommandes compatibles

| Marque | Modèles | Version minimale d’EdgeTX |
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

[Guide de mise à jour d’EdgeTX](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Installation

1. [Téléchargez le ZIP pour EdgeTX](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) ou [créez-le à partir des sources](../../CONTRIBUTING.md#build-and-check-a-package). Décompressez-le à la racine du support de stockage de la radiocommande.
2. Choisissez un modèle de jeu dont les modules RF sont désactivés ou réglez **Internal RF** et **External RF** sur **Off** dans **Model Setup**. Ultra Dot vérifie les deux modules au lancement et pendant la partie. Si l’avertissement RF s’affiche, réglez les deux sur **Off**, puis relancez le jeu. [Configuration commune EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.fr.md)
3. Ouvrez **SYS → Tools → Ultra Dot**. Si l’onglet **Apps** est présent, ouvrez-le d’abord. Appuyez sur **OK** pour commencer ou actionnez l’interrupteur indiqué sur l’écran titre.

Dirigez le vaisseau avec le manche droit. **RTN** permet de quitter le jeu. Le jeu reprend la langue des menus d’EdgeTX si elle est prise en charge. Sinon, il s’affiche en anglais. [Récupérer le score](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Compiler et contribuer

[Guide de contribution](../../CONTRIBUTING.md) · [Essayez votre première modification](../../CONTRIBUTING.md#make-your-first-shared-change) · [Partagez votre retour](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Licence

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Ancienne mention de licence MIT](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
