<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Idiomas · <strong>Español</strong></summary>

<p>
  <a href="../../README.md">English</a> · <strong>Español</strong> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Descarga el ZIP para EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Todas las versiones</a></p>

<p align="center">Un juego arcade gratuito para EdgeTX.</p>

<p align="center"><a href="#instalación">Instala y juega</a> · <a href="#radios-compatibles">Radios compatibles</a> · <a href="#capturas">Capturas</a> · <a href="#compila-y-contribuye">Contribuye</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Más juegos</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Portada de Ultra Dot con la nave esférica frente a una flota alienígena" width="840"></p>

## Capturas

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Núcleo oscuro y anillo de acreción de Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Arena de Ultra Dot con la nave del jugador y varias amenazas" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Tres naves alienígenas turquesas en formación" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Pantalla de resultados de Ultra Dot con el nivel alcanzado y el récord personal" width="360"></td>
  </tr>
</table>

<sub>Capturas del simulador de la TX-15.</sub>

## Juega con EdgeTX de serie

Ultra Dot funciona con EdgeTX de serie en las siguientes radios STM32H7 con pantalla a color.

### Radios compatibles

| Marca | Modelos | Versión mínima de EdgeTX |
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

[Guía de actualización de EdgeTX](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Instalación

1. [Descarga el ZIP para EdgeTX](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) o [compílalo a partir del código fuente](../../CONTRIBUTING.md#build-and-check-a-package). Extráelo en la raíz del almacenamiento de la radio.
2. Elige un modelo de juego con la RF desactivada o pon **Internal RF** y **External RF** en **Off** en **Model Setup**. Ultra Dot comprueba ambos módulos al arrancar y durante la partida. Si aparece el aviso de RF, pon ambos en **Off** y vuelve a abrir el juego. [Configuración común de EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.es.md)
3. Abre **SYS → Tools → Ultra Dot**. Si hay una pestaña **Apps**, ábrela primero. Pulsa **OK** para empezar o usa el interruptor que indica la pantalla de título.

Mueve la nave con el stick derecho. Pulsa **RTN** para salir. El juego usa el idioma del menú de EdgeTX si es compatible. En los demás casos, usa el inglés. [Recuperar la puntuación](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Compila y contribuye

[Guía de contribución](../../CONTRIBUTING.md) · [Prueba tu primer cambio](../../CONTRIBUTING.md#make-your-first-shared-change) · [Cuenta cómo te fue](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Licencia

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Aviso anterior de la licencia MIT](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
