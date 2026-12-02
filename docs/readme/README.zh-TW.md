<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 語言 · <strong>繁體中文</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <strong>繁體中文</strong> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>下載 EdgeTX ZIP 壓縮檔</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">所有版本</a></p>

<p align="center">一款可在 EdgeTX 上免費遊玩的街機遊戲。</p>

<p align="center"><a href="#安裝">安裝並遊玩</a> · <a href="#支援的遙控器">支援的遙控器</a> · <a href="#遊戲截圖">遊戲截圖</a> · <a href="#建置與貢獻">參與貢獻</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">更多遊戲</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Ultra Dot 封面，球形太空船面對一支外星艦隊" width="840"></p>

## 遊戲截圖

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Dead Horizon 的黑暗核心與吸積環" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Ultra Dot 競技場中的玩家太空船與迎面而來的威脅" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="三艘藍綠色外星太空船編隊飛行" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Ultra Dot 的結算畫面，顯示達到的關卡與個人紀錄" width="360"></td>
  </tr>
</table>

<sub>截圖來自 TX-15 模擬器。</sub>

## 在原版 EdgeTX 上遊玩

Ultra Dot 可在下表所列的 STM32H7 彩色螢幕遙控器上使用原版 EdgeTX 韌體執行。

### 支援的遙控器

| 品牌 | 型號 | 最低 EdgeTX 版本 |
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

[EdgeTX 更新指南](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### 安裝

1. [下載 EdgeTX ZIP 壓縮檔](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip)或[從原始碼建置](../../CONTRIBUTING.md#build-and-check-a-package)。 將壓縮檔解壓縮至遙控器儲存空間的根目錄。
2. 選擇已關閉射頻的遊戲模型，或在 **Model Setup** 中將 **Internal RF** 和 **External RF** 都設為 **Off**。Ultra Dot 在啟動及遊玩過程中會檢查兩個模組。如果出現射頻警告，請將兩個模組都設為 **Off**，然後重新開啟遊戲。 [EdgeTX 共用設定](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.zh-TW.md)
3. 前往 **SYS → Tools → Ultra Dot**。如果有 **Apps** 分頁，請先開啟它。按 **OK** 或撥動標題畫面上標示的開關，即可開始遊戲。

用右搖桿操控太空船，按 **RTN** 離開。遊戲會跟隨 EdgeTX 的選單語言。如果找不到該設定或遊戲不支援該語言，則使用英文。 [復原個人紀錄](../../CONTRIBUTING.md#recover-a-saved-best-level)

## 建置與貢獻

[貢獻指南](../../CONTRIBUTING.md) · [試著進行第一項修改](../../CONTRIBUTING.md#make-your-first-shared-change) · [分享試玩心得](https://github.com/DefyGravityFPV/ultra-dot/issues)

## 授權條款

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [早期版本的 MIT 授權聲明](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
