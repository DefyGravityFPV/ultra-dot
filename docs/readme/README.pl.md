<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Języki · <strong>Polski</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <strong>Polski</strong> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Pobierz ZIP dla EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Wszystkie wydania</a></p>

<p align="center">Darmowa gra zręcznościowa na EdgeTX.</p>

<p align="center"><a href="#instalacja">Zainstaluj i zagraj</a> · <a href="#obsługiwane-aparatury">Obsługiwane aparatury</a> · <a href="#zrzuty-ekranu">Zrzuty ekranu</a> · <a href="#zbuduj-grę-i-dołącz-do-projektu">Dołącz do projektu</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Więcej gier</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Okładka Ultra Dot z kulistym statkiem kosmicznym naprzeciw floty obcych" width="840"></p>

## Zrzuty ekranu

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Ciemne jądro i pierścień akrecyjny Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Arena Ultra Dot ze statkiem gracza i nadciągającymi zagrożeniami" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Trzy turkusowe statki obcych lecące w szyku" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Ekran wyników Ultra Dot z osiągniętym poziomem i osobistym rekordem" width="360"></td>
  </tr>
</table>

<sub>Zrzuty z symulatora TX-15.</sub>

## Zagraj na standardowym EdgeTX

Ultra Dot działa ze standardowym EdgeTX na wymienionych poniżej aparaturach STM32H7 z kolorowym wyświetlaczem.

### Obsługiwane aparatury

| Marka | Modele | Minimalna wersja EdgeTX |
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

[Instrukcja aktualizacji EdgeTX](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Instalacja

1. [Pobierz ZIP dla EdgeTX](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) lub [zbuduj pakiet z kodu źródłowego](../../CONTRIBUTING.md#build-and-check-a-package). Rozpakuj archiwum do katalogu głównego pamięci aparatury.
2. Wybierz model do gry z wyłączonymi modułami RF albo w **Model Setup** ustaw **Internal RF** i **External RF** na **Off**. Ultra Dot sprawdza oba moduły podczas uruchamiania i w trakcie gry. Jeśli pojawi się ostrzeżenie RF, ustaw oba na **Off** i uruchom grę ponownie. [Wspólna konfiguracja EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.pl.md)
3. Otwórz **SYS → Tools → Ultra Dot**. Jeśli widzisz kartę **Apps**, otwórz ją najpierw. Aby rozpocząć grę, naciśnij **OK** lub użyj przełącznika wskazanego na ekranie tytułowym.

Steruj statkiem prawym drążkiem. Naciśnij **RTN**, aby wyjść. Gra używa języka menu EdgeTX, jeśli go obsługuje. W pozostałych przypadkach wybiera język angielski. [Odzyskaj rekord](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Zbuduj grę i dołącz do projektu

[Poradnik dla współtwórców](../../CONTRIBUTING.md) · [Wypróbuj swoją pierwszą zmianę](../../CONTRIBUTING.md#make-your-first-shared-change) · [Podziel się wrażeniami z rozgrywki](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Licencja

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Wcześniejsza informacja o licencji MIT](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
