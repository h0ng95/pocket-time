# Pocket Time 설치 파일 만들기

[v0.4.5 릴리스](https://github.com/h0ng95/pocket-time/releases/tag/v0.4.5)에서 Windows x64 설치 파일과 macOS 유니버설 DMG를 제공한다. 버전은 `pubspec.yaml`에서 관리한다. 저장 형식은 버전 7, 내보내는 백업 형식은 버전 1이다. 아래 스크립트는 패키지를 만들고 검사한다. 릴리스 게시, 배포용 인증서 서명과 macOS 공증은 별도 단계다.

## v0.4.0 이후 업데이트용 릴리스

v0.3.0 이하는 앱 안에서 업데이트할 수 없다. 최신 버전을 직접 설치한다. v0.4.0부터 아래 방식으로 배포한다.

1. `pubspec.yaml`의 버전과 빌드 번호를 모두 올린다. `lib/updates.dart`의 `appVersion`과 `appBuild`도 맞추고 `fvm flutter test test/updates_test.dart`로 확인한다.
2. 같은 커밋에서 아래 절차로 Windows EXE와 macOS DMG를 만든다. 파일 이름과 버전을 확인하고 두 파일 모두 서명용 PC의 `dist/`에 둔다. 운영체제용 코드 서명 등 파일을 바꾸는 작업은 이 단계에서 끝낸다.
3. 저장소 루트에서 Node.js 22 이상으로 `node packaging/updates.mjs sign`을 실행한다. 이 명령은 게시하지 않는다. `dist/PocketTime-update.json`에 버전, 빌드 번호, 두 파일 크기와 EXE의 SHA-256을 담아 Ed25519로 서명한다. `dist/appcast.xml`에는 [Sparkle](https://sparkle-project.org/documentation/publishing/)이 검증할 DMG 서명이 들어간다.
4. GitHub Releases에서 `vX.Y.Z` 태그의 초안을 만들고 EXE, DMG, `PocketTime-update.json`, `appcast.xml` 네 파일을 함께 올린다. 릴리스 파일을 변경하면 다시 서명한다. 검증을 마친 뒤 최신 정식 릴리스로 공개한다. 커밋 또는 시험판만 올리면 업데이트 알림이 뜨지 않는다.
5. 이전 업데이터 버전의 Windows 설치본과 Applications의 Mac 앱에서 **지금 확인 → 업데이트 후 재실행**으로 실제 버전, 백업, 데이터 보존을 확인한다. Windows 격리 검사에서는 일반 설치와 `/S /UPDATE`를 구분하고 실제 게임을 여는 대신 재실행 요청을 기록한다.

### 서명 키 관리

서명 PC의 사용자 홈 아래 `.pocket-time-signing/updates.pem`에 개인 키가 있다. 별도의 안전한 위치에 백업하고 저장소, 배포 파일, 로그에 넣지 않는다. 기존 설치본은 내장된 공개 키에 맞는 업데이트만 받으므로 다른 컴퓨터에서 서명하려면 기존 키가 필요하다.

`node packaging/updates.mjs init`은 독립 배포판의 최초 키를 만들 때만 사용한다. 생성된 공개 키를 `lib/updates.dart`와 `macos/Runner/Info.plist`에 넣는다. 업데이트 서명과 Windows Authenticode, Apple Developer ID 서명 및 공증은 별개다.

## Windows x64

Visual Studio C++ 데스크톱 도구와 [NSIS 3](https://nsis.sourceforge.io/Download)가 필요하다. 게임을 트레이에서 완전히 종료하고 프로젝트 루트에서 실행한다.

```powershell
fvm flutter pub get
.\packaging\windows\build.ps1 -SmokeTest
```

- [빌드 스크립트](windows/build.ps1)는 Flutter 릴리스 전체와 x64 Visual C++ 런타임 DLL을 묶어 `dist\PocketTime-버전-windows-x64.exe`를 생성한다. 설치된 컴파일러나 런타임을 찾지 못하면 `-Compiler`에 makensis.exe 경로, `-Runtime`에 Microsoft.VC*.CRT 폴더를 지정한다.
- 이전 버전에서 업데이트를 검사하려면 `-PreviousBundle`에 따로 보관한 구버전 Release 폴더를 지정한다. 생략하면 같은 버전을 두 번 설치한다. 이미 빌드한 새 Release 폴더를 사용할 때는 `-Bundle`로 지정한다.
- [설치 스크립트](windows/pocket_time.nsi)는 현재 사용자에게만 설치한다. 게임이 실행 중이면 종료를 안내한다. 새 파일을 임시 폴더에 먼저 풀고 기존 앱 폴더와 교체한다. 시작 메뉴 바로 가기와 Windows 앱 제거 항목을 등록한다. 저장 DB와 내보낸 백업은 설치 폴더 바깥에 보관한다.
- 자동 검사는 `.cache` 아래에 임시 경로를 만들고 테스트용 바로 가기와 HKCU 키를 사용한다. 설치 단계마다 실행 파일과 핵심 자산의 해시, 등록 버전, 바로 가기를 확인한다. 제거 후에는 등록 키와 설치 파일이 사라지고 별도 데이터 파일이 유지되는지 확인한다. 이 검사는 실제 사용자의 게임을 실행하거나 기본 설치 경로를 바꾸지 않는다.

## macOS

Mac에서 Xcode와 FVM을 준비하고 프로젝트 루트에서 실행한다.

```sh
fvm flutter pub get
bash packaging/macos/build.sh
```

[DMG 스크립트](macos/build.sh)는 릴리스 앱과 Applications 바로 가기를 담는다. 이미지를 검사하고 읽기 전용으로 마운트해 임시 Applications 폴더에서 앱 교체, 실행 파일 대조, 제거와 별도 데이터 보존을 확인한다. 선택 인수로 이전 `pocket_time.app` 경로를 전달할 수 있다. 결과는 `dist/PocketTime-버전-macos.dmg`에 생성된다.

### GitHub Actions에서 DMG 만들기

1. [macOS DMG 워크플로](https://github.com/h0ng95/pocket-time/actions/workflows/macos-dmg.yml)에서 **Run workflow**를 누르고 빌드할 브랜치를 선택한다. 커밋을 푸시할 때는 자동 실행되지 않는다.
2. [워크플로](../.github/workflows/macos-dmg.yml)는 `.fvmrc`의 Flutter 버전과 `pubspec.lock`을 사용한다. 임시 설치본의 서명 무결성과 arm64·x86_64 포함 여부를 확인하고 앱을 실행해 게임 DB가 열리는지 검사한다.
3. 성공한 실행의 **Artifacts**에서 `PocketTime-macOS`를 받아 압축을 푼다. 보관 기간은 3일이다. 터미널에서 `shasum -a 256 -c SHA256SUMS`로 확인하고 DMG를 해당 버전의 릴리스에 첨부한다. 릴리스 노트에는 DMG 자체의 해시를 기재한다.

## v0.3.0 확인 기록

- [v0.3.0 소스](https://github.com/h0ng95/pocket-time/tree/v0.3.0)로 두 설치 파일을 만들었다. Windows 설치 프로그램은 영어·한국어·일본어를 지원한다. 격리한 경로에 v0.2.0 태그로 빌드한 앱을 설치하고 v0.3.0으로 업데이트한 뒤 제거했다. 설치 파일 대조, 등록 버전, 바로 가기, 별도 데이터 보존 검사를 통과했다.
- macOS 26에서 [DMG 빌드 워크플로](../.github/workflows/macos-dmg.yml)와 Xcode 26.6으로 만든 DMG를 마운트해 동일 버전 앱 교체, 한국어·일본어 메뉴 포함, 서명 무결성, 앱 실행과 게임 DB 열기, 제거 후 별도 데이터 보존을 검사했다. 최소 버전은 macOS 12.0이다. arm64와 x86_64 포함 여부를 확인했고 Intel 실기 테스트는 진행하지 않았다.
- Windows EXE는 코드 서명이 없다. macOS 앱은 임시 서명 상태이며 Apple Developer ID 서명과 공증은 받지 않았다.

## v0.2.0 확인 기록

Windows에서 0.1.0 설치, 0.2.0 업데이트와 제거를 위의 격리된 방식으로 확인했다. 개발용 0.2.0 릴리스 실행본이 기존 0.1.0의 실제 진행 기록을 이어받는 것도 별도로 확인했다.

macOS 26의 Apple Silicon 러너에서 Xcode 26.6으로 빌드했다. DMG 마운트, 동일 버전 앱 교체, DB 열기, 제거와 별도 테스트 파일 보존을 확인했다. 최소 운영체제는 앱 설정 기준 macOS 12.0이다. Intel용 실행 코드는 포함 여부를 검사했고 Intel Mac에서 직접 실행하지는 않았다. 앱은 임시 서명 상태이며 Apple Developer ID 서명과 공증은 받지 않았다.

깨끗한 Windows와 실제 Mac에서는 아래 항목을 추가로 확인한다.

1. Flutter가 없는 환경에서 설치하고 시작 메뉴 또는 Applications에서 연다. 첫 파트너를 고르고 백업을 내보낸다.
2. 게임 창을 닫고 트레이나 메뉴 막대에서 다시 연다. 앱을 완전히 종료하고 새 버전으로 교체한다.
3. 구버전에서 저장한 파트너, 집중 기록, 도감, 보유 물품과 커스텀 그림을 대조한다. 타이머가 진행 중이었다면 남은 시간까지만 정산한다. 자동 탐험만 켜져 있었거나 일시 정지한 기록은 재개 전까지 보상이 늘지 않아야 한다.
4. 앱을 제거한 뒤 다시 설치해 저장 기록을 확인한다. 별도 테스트 사용자로 백업을 복원하고 ‘복원 직전으로’도 검사한다.
