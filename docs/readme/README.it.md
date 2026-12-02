<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Lingue · <strong>Italiano</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <strong>Italiano</strong> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Scarica lo ZIP per EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Tutte le versioni</a></p>

<p align="center">Un gioco arcade gratuito per EdgeTX.</p>

<p align="center"><a href="#installazione">Installa e gioca</a> · <a href="#radio-compatibili">Radio compatibili</a> · <a href="#immagini-di-gioco">Immagini di gioco</a> · <a href="#compila-e-contribuisci">Contribuisci</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Altri giochi</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Copertina di Ultra Dot con un’astronave sferica di fronte a una flotta aliena" width="840"></p>

## Immagini di gioco

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Nucleo oscuro e anello di accrescimento di Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Arena di Ultra Dot con la nave del giocatore e minacce in arrivo" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Tre navi aliene turchesi in formazione" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Schermata dei risultati di Ultra Dot con il livello raggiunto e il record personale" width="360"></td>
  </tr>
</table>

<sub>Immagini riprese nel simulatore del TX-15.</sub>

## Gioca con EdgeTX standard

Ultra Dot funziona con EdgeTX standard sulle radio STM32H7 con schermo a colori elencate qui sotto.

### Radio compatibili

| Marca | Modelli | Versione minima di EdgeTX |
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

[Guida all’aggiornamento di EdgeTX](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Installazione

1. [Scarica lo ZIP per EdgeTX](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) o [compilalo dal codice sorgente](../../CONTRIBUTING.md#build-and-check-a-package). Estrai lo ZIP nella cartella principale della memoria della radio.
2. Seleziona un modello di gioco con i moduli RF disattivati oppure imposta **Internal RF** ed **External RF** su **Off** in **Model Setup**. Ultra Dot controlla entrambi i moduli all’avvio e durante la partita. Se compare l’avviso RF, imposta entrambi su **Off** e riapri il gioco. [Configurazione EdgeTX condivisa](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.it.md)
3. Apri **SYS → Tools → Ultra Dot**. Se è presente la scheda **Apps**, aprila prima. Premi **OK** per iniziare oppure usa l’interruttore indicato nella schermata iniziale.

Sposta la nave con lo stick destro. Premi **RTN** per uscire. Il gioco usa la lingua dei menu di EdgeTX se è supportata. Altrimenti usa l’inglese. [Recupera il tuo record](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Compila e contribuisci

[Guida per contribuire](../../CONTRIBUTING.md) · [Prova la tua prima modifica](../../CONTRIBUTING.md#make-your-first-shared-change) · [Raccontaci com’è andata la partita di prova](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Licenza

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Avviso precedente della licenza MIT](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
