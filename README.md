# Clipboard for macOS

Windows의 클립보드 기록(`Win + V`)처럼, **여러 장의 스크린샷과 복사한 텍스트를 기억해 두고 단축키로 골라 바로 붙여넣기**할 수 있는 오픈소스 macOS 앱입니다.

외부 라이브러리 없이 순수 Swift + AppKit으로 제작되어, 최신 앱들이 지원하지 않는 **구형 macOS(macOS 10.15 Catalina / macOS 11 Big Sur)**부터 최신 macOS까지 가볍고 빠르게 동작합니다.

## 주요 기능

- **다중 스샷 & 텍스트 클립보드 기록**: 여러 번 캡처한 스크린샷(썸네일 미리보기 지원)과 복사한 텍스트를 순서대로 자동 저장
- **구형 macOS 완벽 호환**: `macOS 10.15+` (Intel) / `macOS 11.0+` (Apple Silicon) 유니버설 바이너리, 외부 의존성 0개
- **선택 즉시 바로 붙여넣기**: 항목 클릭, `Enter`, 또는 `⌘1~9`로 현재 작업 중인 앱에 즉시 붙여넣기
- **사용자 지정 단축키**: 기본값 `⌥⇧V` (`Option + Shift + V`), 설정 창에서 충돌 없는 원하는 단축키로 직접 변경 가능
- **팝업 위치 선택**: 기본 화면 우측 하단 *(설정에서 마우스 커서 근처 / 화면 중앙으로 변경 가능)*
- **검색 · 상단 고정(Pin) · 삭제**: 실시간 필터 검색, 자주 쓰는 항목 고정(`⌘P`), 개별 삭제(`⌘⌫`)
- **로컬 전용 & 개인정보 보호**: 모든 기록은 내 맥에만 저장되며, 비밀번호 관리자의 민감 복사 항목(`Concealed`/`Transient`)은 자동 제외

---

## 설치 방법

### 방법 1: GitHub Releases에서 바로 다운로드 (가장 쉬움)
1. [Releases](https://github.com/yisatgod01/clipboard-for-macos/releases) 페이지에서 `Clipboard-for-macOS-Universal.zip` 다운로드 후 압축 해제
2. `Clipboard for macOS.app`을 `응용 프로그램(Applications)` 폴더로 이동
3. 처음 실행 시 macOS 보안 경고가 뜨면 **우클릭 → 열기** 또는 터미널에서 아래 명령어 1회 실행:
   ```bash
   xattr -cr "/Applications/Clipboard for macOS.app"
   ```

### 방법 2: 맥북에서 직접 빌드하기 (Xcode 불필요)
Apple Command Line Tools만 있으면 5초 안에 빌드됩니다.

```bash
git clone https://github.com/yisatgod01/clipboard-for-macos.git
cd clipboard-for-macos
./scripts/build.sh --install
```

*(Command Line Tools가 없다면 먼저 `xcode-select --install` 실행)*

---

## 처음 사용 시 권장 설정 2가지

### 1. 자동 붙여넣기 권한 허용 (1회)
클립보드 항목을 선택했을 때 **바로 붙여넣기(`⌘V` 자동 입력)** 되려면 손쉬운 사용 권한이 필요합니다.
- **시스템 환경설정 → 보안 및 개인 정보 보호 → 개인 정보 보호 → 손쉬운 사용**에서 `Clipboard for macOS` 체크
- *(권한을 켜지 않아도 클립보드 복사는 동작하며, 수동으로 `⌘V` 하면 됩니다)*

### 2. 스크린샷 여러 장을 클립보드에 바로 저장하는 팁
macOS 기본 스크린샷(`⌘⇧4`)은 파일로만 저장됩니다. 아래처럼 바꾸면 스샷이 곧장 클립보드 목록에 쌓입니다.
- **단발성**: `Control + Cmd + Shift + 4`로 영역 캡처
- **기본값 변경 (추천)**: `Cmd + Shift + 5` → **옵션** → 저장 위치를 **클립보드**로 선택

---

## 단축키 요약

| 동작 | 단축키 |
|---|---|
| 클립보드 팝업 열기 / 닫기 | `⌥⇧V` *(설정에서 변경 가능)* |
| 항목 선택 및 바로 붙여넣기 | 클릭 또는 `↑`/`↓` + `Enter` |
| 상위 1~9번 항목 즉시 붙여넣기 | `⌘1` ~ `⌘9` |
| 선택한 항목 상단 고정 / 해제 | `⌘P` |
| 선택한 항목 삭제 | `⌘⌫` |
| 팝업 닫기 | `Esc` 또는 바깥 영역 클릭 |

---

## 라이선스

[MIT License](LICENSE)
