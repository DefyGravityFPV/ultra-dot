<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 语言 · <strong>简体中文</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <strong>简体中文</strong> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>下载 EdgeTX ZIP 压缩包</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">所有版本</a></p>

<p align="center">一款可在 EdgeTX 上免费游玩的街机游戏。</p>

<p align="center"><a href="#安装">安装并游玩</a> · <a href="#支持的遥控器">支持的遥控器</a> · <a href="#游戏截图">游戏截图</a> · <a href="#构建与贡献">参与贡献</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">更多游戏</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Ultra Dot 封面，球形飞船面对一支外星舰队" width="840"></p>

## 游戏截图

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Dead Horizon 的黑暗核心和吸积环" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Ultra Dot 竞技场中的玩家飞船和迎面而来的危险" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="三艘蓝绿色外星飞船编队飞行" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Ultra Dot 的结算画面，显示到达的关卡和个人纪录" width="360"></td>
  </tr>
</table>

<sub>截图来自 TX-15 模拟器。</sub>

## 在原版 EdgeTX 上游玩

Ultra Dot 可在下表所列的 STM32H7 彩屏遥控器上使用原版 EdgeTX 固件运行。

### 支持的遥控器

| 品牌 | 型号 | 最低 EdgeTX 版本 |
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

### 安装

1. [下载 EdgeTX ZIP 压缩包](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip)或[从源代码构建](../../CONTRIBUTING.md#build-and-check-a-package)。 将压缩包解压到遥控器存储空间的根目录。
2. 选择一个关闭射频的游戏模型，或在 **Model Setup** 中将 **Internal RF** 和 **External RF** 都设为 **Off**。Ultra Dot 在启动和游玩时都会检查这两个模块。如果看到射频警告，请把两个模块都设为 **Off**，然后重新打开游戏。 [EdgeTX 通用设置](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.zh-CN.md)
3. 进入 **SYS → Tools → Ultra Dot**。如有 **Apps** 选项卡，请先打开它。按 **OK** 或拨动标题画面上标示的开关，即可开始游戏。

用右摇杆操控飞船，按 **RTN** 退出。游戏会跟随 EdgeTX 的菜单语言。菜单语言不可用或不受支持时，游戏以英语显示。 [恢复个人纪录](../../CONTRIBUTING.md#recover-a-saved-best-level)

## 构建与贡献

[贡献指南](../../CONTRIBUTING.md) · [尝试进行第一次修改](../../CONTRIBUTING.md#make-your-first-shared-change) · [分享试玩反馈](https://github.com/DefyGravityFPV/ultra-dot/issues)

## 许可证

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [早期版本的 MIT 许可证声明](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
