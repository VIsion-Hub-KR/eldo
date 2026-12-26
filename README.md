<!--
title: "ELDO · Vision Hub Custom Features"
summary: "macOS용 ELDO에 적용한 여섯 가지 변경과 검증 기록을 안내합니다."
tags: [ELDO, macOS, Vision Hub]
created: "2026.12.22.(화) 오후 6:09"
updated: "2026.12.22.(화) 오후 11:50"
version: "1.2"
-->

<div align="center">

<a href="https://eldobrowser.com">
  <img src="docs/hero-banner.png" alt="ELDO  — One Human. A Full Company. On Autopilot." width="100%" />
</a>

<br />
<br />

<p>
  <a href="https://eldobrowser.com"><img src="https://img.shields.io/badge/DOWNLOAD-ELDO-D6892A?style=for-the-badge&labelColor=0B0A09" alt="Download ELDO" /></a>
  <a href="https://eldobrowser.com/downloads/ELDO-macOS-arm64.dmg"><img src="https://img.shields.io/badge/macOS-Apple_Notarized-141210?style=for-the-badge&logo=apple&logoColor=F4CE86" alt="macOS Apple Notarized" /></a>
  <a href="https://eldobrowser.com/downloads/ELDO-Windows-x64-Setup.exe"><img src="https://img.shields.io/badge/Windows-64--bit-141210?style=for-the-badge&logo=windows&logoColor=F4CE86" alt="Windows 64-bit" /></a>
</p>

<p>
  <strong>English</strong> &nbsp;·&nbsp;
  <a href="README.ko.md">한국어</a> &nbsp;·&nbsp;
  <a href="https://eldobrowser.com">eldobrowser.com</a> &nbsp;·&nbsp;
  <a href="https://www.youtube.com/@CONNECT-AI-LAB">CONNECT AI LAB</a>
</p>

<br />

<h3>Connect Once. Let It Run.</h3>

<p>
  13 open-source AI agents. One browser. <b>You hold the keys.</b><br />
  <sub>Claude Code · Codex · Antigravity · Cursor · Zero npm dependencies · MIT</sub>
</p>

</div>

## Vision Hub Custom Features

[설치](#설치) · [기능별 기록](#기능별-기록) · [작업 번호 복구](#group-number) · [ELDO 원본 안내](#eldo-upstream) · [작업로그](#작업로그) · [한국어 사용법](README.ko.md)

> **3줄 요약**
> - AI가 조작할 때는 금색, 사용자가 조작할 때는 파란색으로 창을 표시합니다.
> - AI가 안내한 작업 번호로 탭 그룹을 찾고, 같은 사이트는 기존 창에서 엽니다.
> - 아래 기능은 `custom/install.sh` 명령 하나로 macOS에 설치합니다. `npx eldobrowser`는 이 기능을 설치하지 않습니다.

### 설치

**준비물**: macOS, [ELDO 앱](https://eldobrowser.com) 0.8.25, Node.js, Python 3, Xcode 명령행 도구(`xcode-select --install`).

```sh
git clone https://github.com/VIsion-Hub-KR/eldo.git
cd eldo
zsh custom/install.sh
```

1. 설치 명령이 준비물을 확인합니다. 빠진 것이 있으면 목록을 보여 주고 멈춥니다.
2. 금빛 프로그램을 이 Mac에서 빌드합니다. 미리 빌드한 실행 파일은 배포하지 않습니다.
3. 자동 재적용 도구를 등록합니다. 진행 중인 AI 작업이 모두 끝나면 ELDO를 한 번 다시 시작합니다. 그 뒤 기능이 켜집니다.
4. 확인: `zsh ~/.local/share/ai-native/eldo-custom/engine/verify.sh --static`. 끝에 `{"ok": true, "fail": []}`가 나오면 정상입니다.

| 하려는 일 | 명령 |
| --- | --- |
| 새 코드로 갱신 | `git pull` 후 `zsh custom/install.sh` |
| 기능 하나 끄기 | `zsh custom/uninstall.sh glow` (`tab-title-stable`, `window-reuse`, `tab-space-number`도 같음) |
| 끈 기능 다시 켜기 | `zsh custom/install.sh` |
| 모두 끄기 | `zsh custom/uninstall.sh --all` |

> **주의**
> - ELDO가 새 버전으로 업데이트되면 자동 재적용 도구가 수정 자리를 다시 찾습니다. 자리를 찾지 못하면 일부만 고치지 않고 멈춥니다. 알림이 뜨면 이 저장소에 이슈를 남겨 주세요.
> - 시험한 환경은 Apple Silicon Mac과 ELDO 0.8.25입니다. 첫 설치는 빈 홈 폴더에 원본 0.8.25를 두고 시험했습니다. 적용 결과는 작성자의 Mac과 파일 단위로 같았습니다.
> - 기능은 ELDO 프로그램 파일을 직접 고칩니다. 바꾸기 전 원본은 `~/.local/share/ai-native/eldo-custom/pristine/`에 보관합니다.

| 폴더 | 내용 |
| --- | --- |
| `custom/engine/` | 기능 적용, 업데이트 감지, 재시작, 점검 |
| `custom/core/` | 설치·끄기 본체 (`install.sh`가 호출) |
| `custom/glow/` | 금색·파란색 테두리 (#1, #2) |
| `custom/tab-title-stable/` | 그룹 이름 고정 (#3) |
| `custom/window-reuse/` | 기존 창 재사용 (#4) |
| `custom/tab-space-number/` | 작업 번호 표시 (#5) |

### 기능별 기록

| 기능 | 사용 중 달라지는 점 | 확인 범위 |
| --- | --- | --- |
| [금빛 테두리 #1](https://github.com/VIsion-Hub-KR/eldo/issues/1) | AI가 쓰는 창 아래에서 금빛이 1초 동안 올라옵니다. | 맥북의 새 연결과 기존 연결에서 위치 확인 |
| [파란색 테두리 #2](https://github.com/VIsion-Hub-KR/eldo/issues/2) | 직접 조작할 차례에 파란색으로 바뀝니다. | 제어권 전환 10회 확인 |
| [그룹 이름 고정 #3](https://github.com/VIsion-Hub-KR/eldo/issues/3) | 제어권이 바뀌어도 이름을 유지해 옆 탭이 밀리지 않도록 합니다. | 제목 반환값 확인 |
| [기존 창 재사용 #4](https://github.com/VIsion-Hub-KR/eldo/issues/4) | 같은 사이트의 창에 새 작업 탭을 엽니다. 기존 탭은 유지합니다. | 맥북에서 창과 탭 확인 |
| [작업 번호 표시 #5](https://github.com/VIsion-Hub-KR/eldo/issues/5) | AI가 `#281`을 안내하면 `#281 mcp` 그룹을 찾습니다. | 맥북 세션에서 기존 그룹 2개와 새 그룹 1개의 번호 확인 |
| [업데이트 후 재적용 #6](https://github.com/VIsion-Hub-KR/eldo/issues/6) | 변경된 버전을 확인하고 작업이 끝난 뒤 다시 시작합니다. | 두 Mac에서 0.8.25 사본 재검사 통과 |

![AI가 작업하는 금색 창과 사용자가 조작하는 파란색 창의 비교 도식](https://raw.githubusercontent.com/VIsion-Hub-KR/eldo/assets/issue-2/comparison.svg)

*이해를 돕기 위한 도식입니다. 각 기능의 동작과 확인 방법은 위 이슈에서 볼 수 있습니다.*

<a id="group-number"></a>

### 작업 번호가 보이지 않을 때

AI가 `#281`을 안내하면 탭 그룹에서 **`#281 mcp`** 를 찾습니다. `mcp`만 보이면 확장 프로그램이 이전 코드를 사용 중일 수 있습니다. 설치 검사를 통과해도 열린 창에는 변경이 늦게 반영될 수 있습니다.

1. 복구 기능이 설치된 Mac에서 `cab wall`로 **ELDO Live Wall**을 엽니다.
2. 기존 작업을 유지하고 그룹 앞에 안내받은 번호가 붙는지 확인합니다. 확장이 새 코드를 읽을 때까지 Live Wall을 열어 둡니다.
3. 진행 중인 작업과 사용자 인계가 끝나면 자동 재적용 도구가 확장을 다시 읽습니다. 이후 Live Wall을 닫고 새 작업 번호를 확인합니다.

**복구 범위**는 현재 프로필에서 ELDO가 관리하는 활성 그룹입니다. 작업 번호만 기존 이름 앞에 붙입니다. 완료 그룹과 사용자가 만든 그룹은 건드리지 않습니다.

**검증 범위**는 macOS의 연결 도구 0.8.25와 확장 0.8.25.49773입니다. 실행 중인 맥북의 세션 기록에서 번호를 확인했습니다. 별도 환경에서 작업 두 개를 동시에 열고 인계와 복귀를 시험했습니다. 화면 표시와 재시작 후의 동작, 맥미니의 실제 그룹은 추가 확인이 필요합니다.

[버그 기록 #9](https://github.com/VIsion-Hub-KR/eldo/issues/9) · [호환성 기록 #8](https://github.com/VIsion-Hub-KR/eldo/issues/8) · [복구 코드와 검사](custom/tab-space-number/)

<details>
<summary>코드 구성과 테스트 방법</summary>

- `mod.json`은 별도 macOS용 사용자 수정 도구가 읽는 규칙입니다. Live Wall에 적용하는 코드도 이 파일에 있습니다. 이 저장소에는 수정 도구와 브라우저 본체가 포함되지 않습니다.
- `status_groups.py`는 기본 프로필의 세션 기록을 읽어 그룹 번호가 작업 번호와 일치하는지 검사합니다. 읽을 수 없는 기록은 미확인으로 둡니다.
- `check.mjs`는 수정 규칙을 적용한 확장 폴더에서 제목과 색상 조합을 검사합니다. 아래 모의 시험에는 실제 프로필이 필요하지 않습니다.

```sh
node --test custom/tab-space-number/live-wall.test.mjs
python3 -B -m unittest discover -s custom/tab-space-number -p 'test_*.py'
```

</details>

---

<a id="eldo-upstream"></a>

```bash
npx eldobrowser
```

<p align="center">
  <sub>Connects the ELDO on this computer to Claude Code, Codex, Antigravity and Cursor, and tells you which ones are connected. Install ELDO from <a href="https://eldobrowser.com">eldobrowser.com</a> first.</sub>
</p>

<p align="center">
  <img src="docs/cli-preview.png" alt="ELDO CLI — 13 Open-Source AI Agents" width="100%" />
</p>

<br />

## 01 · Connect. &nbsp;&nbsp; 02 · Autopilot. &nbsp;&nbsp; 03 · Hold the Keys.

| | |
| :--- | :--- |
| **Isolated Gold Spaces** | Agents work inside separate gold-framed windows. Your tabs stay untouched. |
| **No Secrets Touched** | Passwords, 2FA, and checkouts pause automatically and hand control back to you. |
| **On-Device Sessions** | Cookies and logins stay strictly on your computer (`127.0.0.1`, `0600` token). |

<br />

## 13 Open-Source Agents · One Browser

### Browser-Powered Operations (6) — `Works with ELDO`

| ID | Agent | Role |
| :--- | :--- | :--- |
| `developer` | [**AI Developer**](https://github.com/wonseokjung/connect-ai-developer) | Payments (Toss, Stripe, Paddle), DB, GitHub & live deploy |
| `accountant` | [**Tax & Hometax**](https://github.com/wonseokjung/connect-ai-accountant) | Receipts, cards & Hometax in your logged-in browser |
| `marketer` | [**24/7 Marketer**](https://github.com/wonseokjung/connect-ai-marketer) | 8 agents across YouTube Studio, X, Threads & Instagram |
| `writer` | [**Autonomous Writer**](https://github.com/wonseokjung/connect-ai-writer) | Research, fact-checked posts in your voice & browser drafts |
| `analyst` | [**Biz Analyst**](https://github.com/wonseokjung/reversebusiness) | Dissect any business URL and architect your own version |
| `image` | [**AI Image**](https://github.com/wonseokjung/connect-ai-image) | Local ComfyUI + FLUX or browser Gemini/ChatGPT studio |

> **Looking for Autonomous HQ (`hq`)?**  
> Autonomous HQ graduated from an open-source repo into the standalone desktop app **[OPCT (https://opct.ai)](https://opct.ai)** (free for macOS & Windows). All 13 agents above remain public MIT open-source.

### Creative & Media Studio (7)

| ID | Agent | Role |
| :--- | :--- | :--- |
| `slides` | [**Slide Deck**](https://github.com/wonseokjung/connect-ai-slides-web) | Motion-first 3D web decks & PowerPoint (`.pptx`) |
| `three` | [**3D Web**](https://github.com/wonseokjung/connect-ai-three) | Interactive Three.js scenes & frame-exact film |
| `motion` | [**Motion Graphics**](https://github.com/wonseokjung/connect-ai-motion) | 16:9 & 9:16 motion films from 83 visual scenes |
| `video-motion` | [**Video Motion**](https://github.com/wonseokjung/connect-ai-video-motion) | 80 body-aware graphics around talking-head footage |
| `xr` | [**WebXR**](https://github.com/wonseokjung/connect-ai-xr) | Passthrough AR & VR apps for Meta Quest & desktop |
| `product-photo` | [**Product Photo**](https://github.com/wonseokjung/connect-ai-product-photo) | Phone shots to studio commerce photography |
| `localizer` | [**Localizer**](https://github.com/wonseokjung/connect-ai-localizer) | Native-grade rewriting in English, Japanese & Spanish |

<br />

<details>
<summary><b>Hire Commands &amp; Curated Teams</b></summary>

<br />

```bash
# Preview team install (dry-run by default)
npx eldobrowser hire --team solo-founder --dry-run

# Hire into Claude Code, Antigravity, Codex, or Cursor (needs Git: https://git-scm.com/downloads)
npx eldobrowser hire --team solo-founder --yes   # Dev + Accountant + Marketer + Writer + Analyst
npx eldobrowser hire --team browser-crew --yes   # All 6 Browser-Powered Agents
npx eldobrowser hire --team studio --yes         # All 7 Studio Agents
npx eldobrowser hire --all --yes                 # All 13 Open-Source Agents

# Ready-to-paste trigger prompts & environment check
npx eldobrowser prompts --ready
npx eldobrowser info marketer
npx eldobrowser doctor
```

</details>

<details>
<summary><b>Control Plane SDK &amp; Architecture</b></summary>

<br />

<p align="center">
  <img src="docs/ecosystem-diagram.svg" alt="ELDO Architecture" width="100%" />
</p>

```js
import { discoverEldo, createEldoClient } from "./sdk/eldo-client.mjs";

const status = discoverEldo();
if (!status.running) process.exit(0);

const eldo = createEldoClient();
const { spaces } = await eldo.spaces();
const { readyCount, total } = await eldo.crew();
console.log({ readyCount, total, spaces });
```

</details>

<details>
<summary><b>Companion Open-Source Tools</b></summary>

<br />

- [**connect-ai**](https://github.com/wonseokjung/connect-ai) — Local offline coding agent powered by Ollama.
- [**blender-mcp-vibecoding**](https://github.com/wonseokjung/blender-mcp-vibecoding) — Blender MCP 3D vibe-coding scenes & autopilot scripts.

</details>

<br />

<div align="center">
  <sub><b>ELDO</b> · Crafted by <a href="https://www.youtube.com/@CONNECT-AI-LAB">CONNECT AI LAB</a> &amp; <a href="https://www.aicitybuilders.com">AI City Builders</a> · <a href="CONTRIBUTING.md">Contribute</a> · <a href="LICENSE">MIT</a></sub>
</div>

## 작업로그

<details>
<summary><strong>v1.2 · 2026.12.22.(화) · 다른 Mac에서 설치하는 도구 공개</strong></summary>

- 기능 6개의 코드와 설치·끄기 명령을 `custom/`에 올렸습니다.
- 빈 홈 폴더에서 설치와 적용을 시험했습니다. 결과는 작성자의 Mac과 같았습니다.

</details>

<details>
<summary><strong>v1.1 · 2026.12.22.(화) · 작업 번호 누락 복구와 세션 검사</strong></summary>

- 확장 프로그램이 이전 코드를 사용할 때 Live Wall로 번호를 복구하는 방법을 추가했습니다.
- 설치 검사와 실제 그룹 이름 확인을 구분했습니다.

</details>

<details>
<summary><strong>v1.0 · 2026.12.22.(화) · Vision Hub 기능 안내 추가</strong></summary>

- macOS에서 적용한 기능 6개를 해당 이슈와 연결했습니다.
- 실제 창에서 확인한 항목과 코드로 검사한 항목을 구분했습니다.

</details>
