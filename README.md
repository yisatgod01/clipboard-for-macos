# Clipboard for macOS

Windows-style clipboard history (`Win + V`) for macOS — remember multiple screenshots and copied texts, auto-show the popup right when you take a screenshot, and save only the screenshots you want to your chosen folder. Works even on older Macs (**macOS 10.15 Catalina / macOS 11 Big Sur and later**, Intel & Apple Silicon).

<p align="center">
  <img src="docs/demo.gif" alt="Clipboard for macOS — Auto-Popup on Screenshot & Instant Auto-Paste Demo" width="760" />
</p>
<p align="center">
  <sub>Take multiple screenshots (<code>⌘⇧4</code>) → auto-popup appears on the bottom-right → click any clip to paste instantly</sub><br/>
  <sub>스크린샷 여러 장 캡처(<code>⌘⇧4</code>) → 우측 하단 팝업 자동 표시 → 클릭 한 번으로 즉시 붙여넣기</sub>
</p>

<p align="center">
  <img src="docs/screenshot-main.png" alt="Clipboard for macOS — Multiple Screenshots History & Select-to-Save UI" width="330" />
  &nbsp;&nbsp;
  <img src="docs/screenshot-permission.png" alt="Clipboard for macOS — First-run Accessibility Permission Banner" width="330" />
</p>
<p align="center">
  <sub>Left: Multiple screenshots with 1-click Save & Select mode · Right: Built-in first-run Accessibility banner</sub><br/>
  <sub>좌: 여러 장의 스크린샷·1클릭 저장 & 선택 저장 UI · 우: 첫 실행 시 손쉬운 사용 권한 안내 배너</sub>
</p>

---

<details open>
<summary><strong>🇺🇸 English</strong></summary>

<br/>

**Clipboard for macOS** is a lightweight, zero-dependency, open-source clipboard manager written in pure Swift and AppKit. Take screenshots or copy texts, see the popup appear automatically on the bottom-right, paste immediately, or save only the screenshots you want to any folder.

### Features

- **Auto-Popup on Screenshot**: Whenever a screenshot or image is copied to the clipboard, the bottom-right popup appears automatically without pressing a shortcut *(toggleable in Settings)*
- **Save Only Selected Screenshots**: 1-click Save button on every screenshot row, plus **Select & Save** mode to pick multiple screenshots and export them to your chosen folder
- **First-Run Setup Guide**: Guides you on first launch to switch macOS's default screenshot target (`⌘⇧3` / `⌘⇧4`) to Clipboard with a single click (and restore anytime)
- **Screenshots & Text History**: Automatically stores multiple copied texts and screenshots with thumbnail previews
- **Older macOS Compatible**: Runs on **macOS 10.15+ (Intel)** and **macOS 11.0+ (Apple Silicon)** via a single Universal Binary (~500 KB, zero external dependencies)
- **Instant Auto-Paste**: Click any item, press `Enter`, or press `⌘1`–`⌘9` to paste directly into your active app
- **Customizable Shortcut & Position**: Defaults to **`⌘⇧V`** (`Cmd + Shift + V`) and bottom-right corner; both customizable in Settings
- **Bilingual UI**: Switch between **English / 한국어** directly in Settings or the Setup Guide
- **Local & Private**: Stored locally on your Mac only; automatically ignores concealed/transient password manager entries

### Installation

#### Option 1: Download Pre-built DMG Installer (Recommended)
1. Download **`Clipboard-for-macOS-Universal.dmg`** from [Releases](https://github.com/yisatgod01/clipboard-for-macos/releases) and double-click it
2. Drag **`Clipboard for macOS.app`** onto the **`Applications`** folder shortcut inside the window
3. **First launch only (one-time)**: Open `/Applications`, **right-click `Clipboard for macOS.app` → Open → click Open** *(double-clicking is blocked once by macOS Gatekeeper because this free open-source build is not yet Apple-notarized; after opening once via right-click, double-click & auto-launch work normally)*.
   - Or run once in Terminal:
     ```bash
     xattr -cr "/Applications/Clipboard for macOS.app"
     ```

#### Option 2: Build Locally (No Xcode IDE Required)
Requires only Apple Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/yisatgod01/clipboard-for-macos.git
cd clipboard-for-macos
./scripts/build.sh --install
```

### First-Run Setup (Guided Automatically In-App)

On first launch, **Clipboard for macOS** opens a quick Setup Guide for:
1. **macOS Screenshot Target → Clipboard**: By default macOS saves `⌘⇧3` / `⌘⇧4` screenshots only as Desktop files. Click **Set to Clipboard** inside the app (or manually press `⌘⇧5` → Options → Clipboard).
2. **Screenshot Save Folder**: Pick the folder where selected screenshots will be saved (defaults to `~/Desktop`).
3. **Auto-Paste Permission**: Enable `Clipboard for macOS` in **System Settings → Privacy & Security → Accessibility** for instant pasting.

### Keyboard Shortcuts

| Action | Shortcut |
|---|---|
| Open / Close Clipboard Popup | `⌘⇧V` *(customizable in Settings)* |
| Select & Paste Immediately | Click or `↑` / `↓` + `Enter` |
| Quick-Paste Top 1–9 Items | `⌘1` – `⌘9` |
| Pin / Unpin Selected Item | `⌘P` |
| Delete Selected Item | `⌘⌫` |
| Dismiss Popup | `Esc` or click outside |

</details>

<details>
<summary><strong>🇰🇷 한국어</strong></summary>

<br/>

**Clipboard for macOS**는 Windows의 클립보드 기록(`Win + V`)처럼 **여러 장의 스크린샷과 복사한 텍스트를 기억해 두고, 스샷을 찍자마자 우측 팝업으로 바로 확인해 붙여넣거나 원하는 스샷만 지정 폴더에 저장**할 수 있는 오픈소스 macOS 앱입니다.

외부 라이브러리 없이 순수 Swift + AppKit으로 제작되어, 최신 앱들이 지원하지 않는 **구형 macOS(macOS 10.15 Catalina / macOS 11 Big Sur)**부터 최신 macOS까지 가볍고 빠르게 동작합니다.

### 주요 기능

- **스크린샷 복사 시 자동 팝업**: 스크린샷이나 이미지를 복사하면 단축키를 누르지 않아도 우측 하단 팝업이 자동으로 표시됩니다 *(설정에서 ON/OFF 가능)*
- **원하는 스샷만 지정 폴더에 저장**: 각 이미지의 1클릭 저장 버튼과 상단 **선택 저장** 모드로 원하는 스샷만 체크해서 직접 지정한 폴더에 한 번에 저장
- **초기 실행 필수 설정 안내**: 처음 실행 시 macOS 기본 스크린샷(`⌘⇧3`, `⌘⇧4`)을 클립보드 저장으로 바꾸는 원클릭 안내 창 자동 표시 *(언제든 파일 저장으로 복원 가능)*
- **다중 스샷 & 텍스트 클립보드 기록**: 여러 번 캡처한 스크린샷(썸네일 미리보기 지원)과 복사한 텍스트를 순서대로 자동 저장
- **구형 macOS 완벽 호환**: `macOS 10.15+` (Intel) / `macOS 11.0+` (Apple Silicon) 유니버설 바이너리 (약 500 KB, 외부 의존성 0개)
- **선택 즉시 바로 붙여넣기**: 항목 클릭, `Enter`, 또는 `⌘1~9`로 현재 작업 중인 앱에 즉시 붙여넣기
- **사용자 지정 단축키 & 위치**: 기본 **`⌘⇧V` (`Cmd + Shift + V`)**, 우측 하단 *(설정에서 단축키·팝업 위치 변경 가능)*
- **한/영 언어 토글**: 앱 설정 및 초기 안내 창에서 **한국어 / English** 즉시 전환 가능
- **로컬 전용 & 개인정보 보호**: 모든 기록은 내 맥에만 저장되며, 비밀번호 관리자의 민감 복사 항목(`Concealed`/`Transient`)은 자동 제외

### 설치 방법

#### 방법 1: DMG 설치 파일로 바로 다운로드 (추천)
1. [Releases](https://github.com/yisatgod01/clipboard-for-macos/releases) 페이지에서 **`Clipboard-for-macOS-Universal.dmg`** 다운로드 후 더블클릭
2. 열린 창에서 **`Clipboard for macOS.app`**을 옆의 **`Applications`** 폴더 아이콘으로 드래그
3. **최초 1회 실행 방법**: `응용 프로그램(Applications)` 폴더에서 **`Clipboard for macOS.app` 우클릭 → 열기 → 팝업에서 '열기' 클릭** *(무료 오픈소스 빌드라 아직 유료 Apple 공증이 없어 최초 1회만 더블클릭이 차단됩니다. 한 번 열어두면 다음부터는 더블클릭과 재부팅 자동 실행 모두 경고 없이 바로 열립니다.)*
   - 또는 터미널에서 1회 실행:
     ```bash
     xattr -cr "/Applications/Clipboard for macOS.app"
     ```

#### 방법 2: 맥북에서 직접 빌드하기 (Xcode 불필요)
Apple Command Line Tools만 있으면 5초 안에 빌드됩니다 (`xcode-select --install`):

```bash
git clone https://github.com/yisatgod01/clipboard-for-macos.git
cd clipboard-for-macos
./scripts/build.sh --install
```

### 첫 실행 시 자동 안내되는 설정 3가지

앱을 처음 실행하면 초기 설정 안내 창이 자동으로 열립니다:
1. **macOS 기본 스크린샷 → 클립보드 변경**: macOS 기본값(`⌘⇧3`, `⌘⇧4`)은 파일로만 저장됩니다. 앱 내 **클립보드로 변경** 버튼 한 번으로 바로 적용할 수 있습니다 *(수동: `⌘⇧5` → 옵션 → 클립보드)*.
2. **스샷 저장 폴더 지정**: 팝업에서 원하는 스샷만 골라 저장할 폴더를 직접 지정합니다 *(기본값: `~/Desktop`)*.
3. **자동 붙여넣기 권한 허용**: **시스템 환경설정 → 손쉬운 사용**에서 `Clipboard for macOS`를 체크하면 선택 즉시 붙여넣기됩니다.

### 단축키 요약

| 동작 | 단축키 |
|---|---|
| 클립보드 팝업 열기 / 닫기 | `⌘⇧V` *(설정에서 변경 가능)* |
| 항목 선택 및 바로 붙여넣기 | 클릭 또는 `↑` / `↓` + `Enter` |
| 상위 1~9번 항목 즉시 붙여넣기 | `⌘1` ~ `⌘9` |
| 선택한 항목 상단 고정 / 해제 | `⌘P` |
| 선택한 항목 삭제 | `⌘⌫` |
| 팝업 닫기 | `Esc` 또는 바깥 영역 클릭 |

</details>

---

## Roadmap

See [ROADMAP.md](ROADMAP.md) for upcoming features, Apple Notarization & Homebrew distribution plans, and Mac App Store considerations.

## Support · Apple Notarization Goal ☕

**Clipboard for macOS** is 100% free and open source. Because it is not yet signed with a paid Apple Developer ID ($99/yr), macOS currently requires **Right-click → Open** on first launch.

All coffee support goes directly toward **Apple Developer Notarization**, so future releases open cleanly with a single double-click!

> **안내**: 100% 무료 오픈소스로 운영 중이라 아직 유료 Apple Developer 공증(연 $99)이 적용되어 있지 않습니다. Buy Me a Coffee 후원이 모이면 가장 먼저 **Apple 공증**을 적용해, 누구나 경고창 없이 더블클릭만으로 실행할 수 있도록 업데이트할 예정입니다! ☕

<a href="https://buymeacoffee.com/yisatgod01" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" height="40" /></a>

## License

[MIT License](LICENSE)
