<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 Idiomas · <strong>Português (Brasil)</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <strong>Português (Brasil)</strong> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>Baixe o ZIP para EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">Todas as versões</a></p>

<p align="center">Um jogo arcade gratuito para EdgeTX.</p>

<p align="center"><a href="#instalação">Instalar e jogar</a> · <a href="#rádios-compatíveis">Rádios compatíveis</a> · <a href="#capturas-de-tela">Capturas de tela</a> · <a href="#compile-e-contribua">Contribua</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Mais jogos</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="Capa de Ultra Dot com a nave esférica diante de uma frota alienígena" width="840"></p>

## Capturas de tela

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Núcleo escuro e anel de acreção de Dead Horizon" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="Arena de Ultra Dot com a nave do jogador e perigos se aproximando" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="Três naves alienígenas azul-turquesa voando em formação" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="Tela de resultados de Ultra Dot com o nível alcançado e o recorde pessoal" width="360"></td>
  </tr>
</table>

<sub>Imagens capturadas no simulador do TX-15.</sub>

## Jogue no EdgeTX padrão

Ultra Dot funciona com o EdgeTX padrão nos rádios STM32H7 com tela colorida listados abaixo.

### Rádios compatíveis

| Marca | Modelos | Versão mínima do EdgeTX |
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

[Guia de atualização do EdgeTX](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### Instalação

1. [Baixe o ZIP para EdgeTX](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip) ou [compile o jogo a partir do código-fonte](../../CONTRIBUTING.md#build-and-check-a-package). Extraia o ZIP na raiz do armazenamento do rádio.
2. Selecione um modelo de jogo com RF desativada ou, em **Model Setup**, defina **Internal RF** e **External RF** como **Off**. Ultra Dot verifica os dois módulos na abertura e durante a partida. Se o aviso de RF aparecer, defina os dois como **Off** e abra o jogo novamente. [Configuração compartilhada do EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.pt-BR.md)
3. Abra **SYS → Tools → Ultra Dot**. Se houver uma aba **Apps**, abra-a primeiro. Pressione **OK** para começar ou use a chave indicada na tela inicial.

Use o stick direito para mover a nave. Pressione **RTN** para sair. O jogo acompanha o idioma dos menus do EdgeTX quando há suporte. Caso contrário, usa o inglês. [Recuperar o recorde](../../CONTRIBUTING.md#recover-a-saved-best-level)

## Compile e contribua

[Guia de contribuição](../../CONTRIBUTING.md) · [Experimente sua primeira alteração](../../CONTRIBUTING.md#make-your-first-shared-change) · [Conte como foi o teste de jogo](https://github.com/DefyGravityFPV/ultra-dot/issues)

## Licença

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [Aviso anterior da licença MIT](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
