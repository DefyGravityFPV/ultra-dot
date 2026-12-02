<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Мови · <strong>Українська</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <strong>Українська</strong> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Завантажте ZIP-архів для EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Усі випуски</a></p>

<p align="center">Безплатна аркадна гра для EdgeTX.</p>

<p align="center"><a href="#встановлення">Установити й грати</a> · <a href="#підтримувана-апаратура">Підтримувана апаратура</a> · <a href="#знімки-екрана">Знімки екрана</a> · <a href="#зберіть-гру-й-долучайтеся">Долучитися</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio/blob/main/docs/readme/README.uk.md">Інші ігри</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Обкладинка Ultra Dot із кулястим космічним кораблем перед флотом прибульців" width="840"></p>

## Знімки екрана

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Темне ядро й акреційне кільце Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Арена Ultra Dot із кораблем гравця й загрозами, що наближаються" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Три бірюзові кораблі прибульців летять строєм" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Екран результатів Ultra Dot із досягнутим рівнем і особистим рекордом" width="360"></td>
  </tr>
</table>

<sub>Знімки зроблено в симуляторі TX-15.</sub>

## Грайте зі стандартною прошивкою EdgeTX

Ultra Dot працює на наведеній нижче апаратурі STM32H7 із кольоровим екраном і стандартною прошивкою EdgeTX.

### Підтримувана апаратура

| Виробник | Моделі | Мінімальна версія EdgeTX |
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

[Посібник з оновлення EdgeTX](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Встановлення

1. [Завантажте ZIP-архів для EdgeTX](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) або [зберіть його з вихідного коду](../../CONTRIBUTING.md#build-and-check-a-package). Розпакуйте архів у кореневу папку сховища апаратури.
2. Виберіть ігрову модель із вимкненими радіомодулями або встановіть **Internal RF** і **External RF** у положення **Off** у меню **Model Setup**. Ultra Dot перевіряє обидва модулі під час запуску й упродовж гри. Якщо з’явиться попередження про радіомодулі, виберіть **Off** для обох і знову відкрийте гру. [Спільне налаштування EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.uk.md)
3. Відкрийте **SYS → Tools → Ultra Dot**. Якщо є вкладка **Apps**, спочатку відкрийте її. Щоб почати гру, натисніть **OK** або скористайтеся перемикачем, указаним на титульному екрані.

Керуйте кораблем правим стіком. Для виходу натисніть **RTN**. Гра використовує мову меню EdgeTX, якщо підтримує її, а в інших випадках перемикається на англійську. [Відновити рекорд](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Зберіть гру й долучайтеся

[Посібник для учасників](../../CONTRIBUTING.md) · [Спробуйте внести першу зміну](../../CONTRIBUTING.md#make-your-first-shared-change) · [Поділіться враженнями від гри](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Ліцензія

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Попереднє сповіщення про ліцензію MIT](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
