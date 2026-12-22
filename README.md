<!--
title: "ELDO · Vision Hub Custom Features"
summary: "macOS용 ELDO에 적용한 여섯 가지 변경과 검증 기록을 안내합니다."
tags: [ELDO, macOS, Vision Hub]
created: "2026.12.22.(화) 오후 6:09"
updated: "2026.12.22.(화) 오후 6:09"
version: "1.0"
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

[기능별 기록](#기능별-기록) · [ELDO 원본 안내](#eldo-upstream) · [작업로그](#작업로그) · [한국어 사용법](README.ko.md)

> **3줄 요약**
> - AI가 조작할 때는 금색, 사용자가 조작할 때는 파란색으로 창을 표시합니다.
> - AI가 안내한 작업 번호로 탭 그룹을 찾고, 같은 사이트는 기존 창에서 엽니다.
> - 아래 여섯 가지는 macOS에서 별도로 적용한 기능입니다. 이 포크나 아래 설치 명령에는 포함되지 않습니다.

### 기능별 기록

| 기능 | 사용 중 달라지는 점 | 확인 범위 |
| --- | --- | --- |
| [금빛 테두리 #1](https://github.com/VIsion-Hub-KR/eldo/issues/1) | AI가 쓰는 창 아래에서 금빛이 1초 동안 올라옵니다. | 맥북의 새 연결과 기존 연결에서 위치 확인 |
| [파란색 테두리 #2](https://github.com/VIsion-Hub-KR/eldo/issues/2) | 직접 조작할 차례에 파란색으로 바뀝니다. | 제어권 전환 10회 확인 |
| [그룹 이름 고정 #3](https://github.com/VIsion-Hub-KR/eldo/issues/3) | 제어권이 바뀌어도 이름을 유지해 옆 탭이 밀리지 않도록 합니다. | 제목 반환값 확인 |
| [기존 창 재사용 #4](https://github.com/VIsion-Hub-KR/eldo/issues/4) | 같은 사이트의 창에 새 작업 탭을 엽니다. 기존 탭은 유지합니다. | 맥북에서 창과 탭 확인 |
| [작업 번호 표시 #5](https://github.com/VIsion-Hub-KR/eldo/issues/5) | AI가 `#281`을 안내하면 `#281 mcp` 그룹을 찾습니다. | 제목·색상 18개 사례 통과, 실제 화면 확인 대기 |
| [업데이트 후 재적용 #6](https://github.com/VIsion-Hub-KR/eldo/issues/6) | 변경된 버전을 확인하고 작업이 끝난 뒤 다시 시작합니다. | 맥북 0.8.23~0.8.25 사본 시험, 맥미니 0.8.25 재검사 필요 |

![AI가 작업하는 금색 창과 사용자가 조작하는 파란색 창의 비교 도식](https://raw.githubusercontent.com/VIsion-Hub-KR/eldo/assets/issue-2/comparison.svg)

*이해를 돕기 위한 도식입니다. 각 기능의 동작과 확인 방법은 위 이슈에서 볼 수 있습니다.*

---

<a id="eldo-upstream"></a>

```bash
npx eldobrowser
```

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

# Hire into Claude Code, Antigravity, Codex, or Cursor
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
<summary><strong>v1.0 · 2026.12.22.(화) · Vision Hub 기능 안내 추가</strong></summary>

- macOS에서 적용한 기능 6개를 해당 이슈와 연결했습니다.
- 실제 창에서 확인한 항목과 코드로 검사한 항목을 구분했습니다.

</details>
