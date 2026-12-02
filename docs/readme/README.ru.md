<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Языки · <strong>Русский</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <strong>Русский</strong> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Скачайте ZIP-архив для EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Все выпуски</a></p>

<p align="center">Бесплатная аркадная игра для EdgeTX.</p>

<p align="center"><a href="#установка">Установить и играть</a> · <a href="#поддерживаемая-аппаратура">Поддерживаемая аппаратура</a> · <a href="#скриншоты">Скриншоты</a> · <a href="#соберите-игру-и-помогите-проекту">Помочь проекту</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Другие игры</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Обложка Ultra Dot со сферическим звездолётом перед флотом пришельцев" width="840"></p>

## Скриншоты

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Тёмное ядро и аккреционное кольцо Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Арена Ultra Dot с кораблём игрока и приближающимися угрозами" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Три бирюзовых корабля пришельцев летят строем" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Экран результатов Ultra Dot с достигнутым уровнем и личным рекордом" width="360"></td>
  </tr>
</table>

<sub>Снимки сделаны в симуляторе TX-15.</sub>

## Играйте на стандартной прошивке EdgeTX

Ultra Dot работает на перечисленной ниже аппаратуре STM32H7 с цветным экраном и стандартной прошивкой EdgeTX.

### Поддерживаемая аппаратура

| Производитель | Модели | Минимальная версия EdgeTX |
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

[Руководство по обновлению EdgeTX](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Установка

1. [Скачайте ZIP-архив для EdgeTX](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) или [соберите его из исходного кода](../../CONTRIBUTING.md#build-and-check-a-package). Распакуйте архив в корневую папку накопителя аппаратуры.
2. Выберите игровую модель с выключенными радиомодулями или установите **Internal RF** и **External RF** в положение **Off** в меню **Model Setup**. Ultra Dot проверяет оба модуля при запуске и во время игры. Если появится предупреждение о радиомодулях, выберите **Off** для обоих и снова откройте игру. [Общая настройка EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.ru.md)
3. Откройте **SYS → Tools → Ultra Dot**. Если есть вкладка **Apps**, сначала откройте её. Чтобы начать игру, нажмите **OK** или воспользуйтесь переключателем, указанным на титульном экране.

Управляйте кораблём правым стиком. Для выхода нажмите **RTN**. Игра использует язык меню EdgeTX, если поддерживает его, и переключается на английский в остальных случаях. [Восстановить рекорд](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Соберите игру и помогите проекту

[Руководство для участников](../../CONTRIBUTING.md) · [Попробуйте внести первое изменение](../../CONTRIBUTING.md#make-your-first-shared-change) · [Поделитесь впечатлениями от игры](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Лицензия

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Прежнее уведомление о лицензии MIT](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
