# Roadmap — Clipboard for macOS

> **Clipboard for macOS**의 개발 진행 현황, 향후 기능 개선 계획, 그리고 Apple 공증(Notarization) / 배포 전략을 정리한 문서입니다.

---

## ✅ 완료된 마일스톤 (Completed)

### `v0.0.1` — 기본 코어 & 오픈소스 공개
- [x] 순수 Swift + AppKit 기반 무의존성 macOS 메뉴바 앱 구현 (`macOS 10.15+` Intel / `macOS 11.0+` Apple Silicon 유니버설 바이너리)
- [x] 텍스트 + 여러 장의 스크린샷 썸네일 클립보드 기록, 실시간 검색, 상단 고정(`⌘P`), 삭제(`⌘⌫`), `⌘1~9` 빠른 입력
- [x] 선택 즉시 자동 붙여넣기 (`CGEvent` `⌘V` + 손쉬운 사용 권한 안내)
- [x] 사용자 지정 단축키 레코더 (기본값 `⌘⇧V`) 및 팝업 위치 선택 (우측 하단 / 커서 근처 / 화면 중앙)
- [x] 한/영 언어 토글 (앱 내 설정 + `README.md` 토글)
- [x] 로컬 빌드 스크립트(`scripts/build.sh`) 및 GitHub Actions 자동 유니버설 빌드/릴리스 파이프라인

### `v0.0.2` — 스크린샷 워크플로우 완성
- [x] 스크린샷/이미지 복사 시 단축키 없이 우측 하단 팝업 자동 표시 *(설정에서 ON/OFF 가능)*
- [x] 1클릭 개별 스샷 저장 버튼 + **선택 저장** 모드로 원하는 스샷만 지정 폴더에 한 번에 저장
- [x] 최초 실행 시 **초기 설정 안내 창** 자동 표시 (macOS 기본 스샷 `⌘⇧3`/`⌘⇧4`를 클립보드 저장으로 원클릭 전환 + 파일 저장 복원 지원)

### `v0.0.3` ~ `v0.0.4` — 설치 경험 & 자동 실행 안정화
- [x] 재부팅 시 로그인 자동 실행 안정화 (`Aqua` 세션 LaunchAgent, AppTranslocation 경로 자동 복구, `macOS 13+` `SMAppService`, 중복 실행 방지)
- [x] **`.dmg` 설치 이미지 배포** (`Applications` 바로가기 포함) 및 임시 위치 실행 시 **"응용 프로그램 폴더로 이동"** 원클릭 안내 추가
- [x] GitHub Sponsor 버튼(`.github/FUNDING.yml`) & Buy Me a Coffee 후원 링크 연동

---

## 🚧 Phase 1: 실사용 안정화 & UX 고도화 (`v0.0.x` → `v0.1.0`)

실제로 맥북에서 매일 사용하면서 불편한 점을 다듬는 단계입니다.

- [ ] **이미지 크게 보기 (미리보기)**: 스페이스바 또는 호버 시 스크린샷 확대 미리보기
- [ ] **서식 없이 붙여넣기 (Plain Text Paste)**: `⇧↩` 등으로 폰트·색상 제거 후 순수 텍스트 붙여넣기
- [ ] **자동 팝업 자동 닫힘 타이머 옵션**: 스샷 복사 후 자동 표시된 팝업을 N초 뒤 자동으로 닫는 옵션 (선택 가능)
- [ ] **저장 포맷/파일명 옵션**: PNG / JPEG 선택, 파일명 접두사 커스터마이징
- [ ] **특정 앱 제외 목록 (Ignore List)**: 사용자가 지정한 앱에서 복사한 내용은 기록하지 않는 기능
- [ ] **단축키 충돌 감지 안내**: 이미 다른 앱이 점유한 단축키 등록 실패 시 명확한 알림 표시

---

## 🚀 Phase 2: 정식 배포 — Apple 공증(Notarization) & Homebrew (`v0.2.0` → `v1.0.0`)

맥용 클립보드/유틸리티 앱(Raycast, CleanShot X, Rectangle, iTerm2 등)이 채택하는 **가장 이상적인 정식 배포 방식**입니다.

### 왜 Mac App Store보다 Developer ID 공증 직접 배포를 우선하는가?
- Mac App Store는 **App Sandbox**가 필수이며, 샌드박스 환경에서는 다음 핵심 기능이 제한되거나 심사 거절 대상이 됩니다:
  1. 다른 앱에 `⌘V`를 자동 입력하는 `CGEvent` 자동 붙여넣기
  2. `defaults write com.apple.screencapture target clipboard` / `killall SystemUIServer` 원클릭 설정 변경
  3. 구형 macOS(`10.15~12`) 호환 `~/Library/LaunchAgents` 로그인 시 자동 실행
- 반면 **Developer ID 서명 + Apple 공증(Notarization)**으로 배포하면 **샌드박스 제약 없이** 상용 앱과 동일한 설치 경험을 제공합니다.

### 실행 체크리스트
- [ ] **Apple Developer Program 가입** (연 $99)
- [ ] **Developer ID Application 인증서** 발급 및 `.p12` 내보내기
- [ ] **GitHub Actions 자동 서명·공증 파이프라인 구축**
  - GitHub Secrets 등록 (`MACOS_CERT_P12`, `MACOS_CERT_PASSWORD`, `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_SPECIFIC_PASSWORD`)
  - `codesign --options runtime` (Hardened Runtime) 적용
  - `xcrun notarytool submit --wait` + `xcrun stapler staple` 자동화
  - `.dmg` 설치 이미지 생성 *(드래그 앤 드롭으로 Applications 설치)*
- [ ] **공증 적용 후 해결되는 항목 확인**
  - `xattr -cr` 및 "확인되지 않은 개발자" 경고 완전 제거
  - 앱 업데이트(덮어쓰기) 시 손쉬운 사용(Accessibility) 권한 유지
- [ ] **앱 내 자동 업데이트 (Sparkle)** 도입 검토
- [ ] **Homebrew Cask 배포** (`brew install --cask clipboard-for-macos`)

---

## 🏪 Phase 3: Mac App Store 병행 배포 검토 (선택 · 투트랙 전략)

Mac App Store 노출과 후원 수익을 원할 경우, **Maccy와 동일한 투트랙 전략**을 고려할 수 있습니다.

- **GitHub Releases / Homebrew (무료 · 전체 기능)**: 공증된 풀 기능 버전 (자동 붙여넣기 + 원클릭 macOS 스샷 설정 포함)
- **Mac App Store (유료 후원 / 간편 설치 버전)**:
  - App Sandbox 준수 빌드 분리
  - `defaults write` 원클릭 버튼 대신 `⌘⇧5` 수동 안내로 대체
  - `NSOpenPanel` + Security-Scoped Bookmark로 폴더 저장 구현
  - 로그인 시 자동 실행을 `SMAppService` (`macOS 13+`) 분기 처리
  - 자동 붙여넣기 정책은 심사 가이드라인에 맞춰 조정 (클립보드 복사 전용 또는 심사 통과 방식 검증)

---

## 메모 / 아이디어 백로그
- 향후 사용 중 떠오르는 개선 아이디어는 GitHub Issues 또는 이 문서 하단에 자유롭게 기록합니다.
