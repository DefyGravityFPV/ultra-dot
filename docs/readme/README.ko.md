<!-- Source README.md SHA256: 0178939b18de8bb641c1feae1698459e2fb6b6d00fc52cef23f976ab6c7bb21f -->

<details>
<summary>🌐 언어 · <strong>한국어</strong></summary>

<p>
  <a href="../../README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.de.md">Deutsch</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.uk.md">Українська</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <strong>한국어</strong>
</p>

</details>

<h1 align="center">Ultra Dot</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip"><strong>EdgeTX용 ZIP을 다운로드</strong></a> · <a href="https://github.com/DefyGravityFPV/ultra-dot/releases">모든 릴리스</a></p>

<p align="center">EdgeTX에서 즐기는 무료 아케이드 게임입니다.</p>

<p align="center"><a href="#설치">설치하고 플레이하기</a> · <a href="#지원-조종기">지원 조종기</a> · <a href="#스크린샷">스크린샷</a> · <a href="#빌드-및-기여하기">기여하기</a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">다른 게임</a></p>

<p align="center"><img src="../media/ultra-dot-cover.webp" alt="구형 우주선이 외계 함대와 맞서는 Ultra Dot의 표지 그림" width="840"></p>

## 스크린샷

<table>
  <tr>
    <td><img src="../media/ultra-dot-tx15-dead-horizon.png" alt="Dead Horizon의 어두운 핵과 강착 고리" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-gameplay.png" alt="플레이어의 우주선과 다가오는 위협이 보이는 Ultra Dot 경기장" width="360"></td>
  </tr>
  <tr>
    <td><img src="../media/ultra-dot-tx15-three-body.png" alt="대형을 이루어 비행하는 청록색 외계 우주선 세 대" width="360"></td>
    <td><img src="../media/ultra-dot-tx15-results.png" alt="도달한 레벨과 개인 최고 기록을 보여 주는 Ultra Dot 결과 화면" width="360"></td>
  </tr>
</table>

<sub>TX-15 시뮬레이터에서 캡처한 화면입니다.</sub>

## 기본 EdgeTX에서 플레이하기

Ultra Dot은 아래에 나열된 STM32H7 컬러 화면 조종기에서 기본 EdgeTX 펌웨어로 실행됩니다.

### 지원 조종기

| 제조사 | 모델 | 최소 EdgeTX 버전 |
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

[EdgeTX 업데이트 가이드](https://manual.edgetx.org/installing-and-updating-edgetx/updating-your-stm32h7-radio)

### 설치

1. [EdgeTX용 ZIP을 다운로드](https://github.com/DefyGravityFPV/ultra-dot/releases/latest/download/UltraDot-EdgeTX.zip)하거나 [소스 코드에서 빌드](../../CONTRIBUTING.md#build-and-check-a-package)합니다. ZIP을 조종기 저장소의 루트 폴더에 풉니다.
2. RF를 끈 게임용 모델을 선택하거나 **Model Setup**에서 **Internal RF**와 **External RF**를 모두 **Off**로 설정합니다. Ultra Dot은 시작할 때와 플레이 중에 두 모듈을 확인합니다. RF 경고가 나오면 두 모듈을 모두 **Off**로 설정한 뒤 게임을 다시 엽니다. [EdgeTX 공통 설정](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.ko.md)
3. **SYS → Tools → Ultra Dot**을 엽니다. **Apps** 탭이 있으면 먼저 엽니다. **OK**를 누르거나 타이틀 화면에 표시된 스위치를 사용해 게임을 시작합니다.

오른쪽 스틱으로 조종하고 **RTN**을 눌러 나갑니다. 게임은 지원되는 EdgeTX 메뉴 언어를 자동으로 사용합니다. 메뉴 언어를 확인할 수 없거나 지원하지 않으면 영어로 표시합니다. [최고 기록 복구](../../CONTRIBUTING.md#recover-a-saved-best-level)

## 빌드 및 기여하기

[기여 안내서](../../CONTRIBUTING.md) · [첫 번째 변경 사항 만들어 보기](../../CONTRIBUTING.md#make-your-first-shared-change) · [플레이 테스트 소감 공유](https://github.com/DefyGravityFPV/ultra-dot/issues)

## 라이선스

[Ultra Dot Free Distribution License 1.0](../../LICENSE) · [이전 MIT 라이선스 고지](../../LICENSE-MIT)

Ultra Dot was created by DefyGravityFPV / Variable Gravity.
