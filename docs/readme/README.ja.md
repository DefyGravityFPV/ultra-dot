<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 言語 · <strong>日本語</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <strong>日本語</strong> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>EdgeTX 用 ZIP をダウンロード</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">すべてのリリース</a></p>

<p align="center">EdgeTX で遊べる無料のアーケードゲーム。</p>

<p align="center"><a href="#インストール">インストールして遊ぶ</a> · <a href="#対応送信機">対応送信機</a> · <a href="#スクリーンショット">スクリーンショット</a> · <a href="#ビルドと開発への参加">開発に参加する</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">ほかのゲーム</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="球形の宇宙船が異星人の艦隊と対峙する Ultra Dot のカバーアート" width="840"></p>

## スクリーンショット

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Dead Horizon の暗い核と降着円盤" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="プレイヤーの機体と迫り来る脅威が映った Ultra Dot のアリーナ" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="青緑色の異星人の機体が3機で編隊を組んで飛行している場面" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="到達レベルと自己ベストが表示された Ultra Dot のリザルト画面" width="360"></td>
  </tr>
</table>

<sub>TX-15 シミュレーターで撮影。</sub>

## 標準の EdgeTX で遊ぶ

Ultra Dot は、標準の EdgeTX を搭載した以下の STM32H7 カラー画面付き送信機で動作します。

### 対応送信機

| メーカー | 機種 | 最低対応 EdgeTX バージョン |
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

[EdgeTX の更新ガイド](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### インストール

1. [EdgeTX 用 ZIP をダウンロード](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip)するか、[ソースからビルド](../../CONTRIBUTING.md#build-and-check-a-package)します。 送信機のストレージのルートに ZIP を展開します。
2. RF を無効にしたゲーム用モデルを選択するか、**Model Setup** で **Internal RF** と **External RF** をどちらも **Off** にします。Ultra Dot は起動時とプレイ中に両方のモジュールを確認します。RF 警告が表示されたら、両方を **Off** にしてからゲームを開き直します。 [EdgeTX 共通設定](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.ja.md)
3. **SYS → Tools → Ultra Dot** を開きます。**Apps** タブがある場合は、先にそのタブを開きます。**OK** を押すか、タイトル画面に表示されたスイッチを使ってゲームを開始します。

右スティックで機体を操縦します。終了するには **RTN** を押します。ゲームは、対応する EdgeTX のメニュー言語を自動で使用します。言語を取得できない場合や未対応の場合は英語で表示します。 [自己ベストを復元する](../../CONTRIBUTING.md#recover-a-saved-best-level)

## ビルドと開発への参加

[開発参加ガイド](../../CONTRIBUTING.md) · [最初の変更を試す](../../CONTRIBUTING.md#make-your-first-shared-change) · [プレイテストの感想を送る](https://github.com/DefyGravityFPV/ultra-dot/issues)

## ライセンス

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [旧バージョンの MIT ライセンス表示](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
