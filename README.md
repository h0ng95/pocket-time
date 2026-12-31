<p align="center">
  <strong>한국어</strong> · <a href="README.en.md">English</a> · <a href="README.ja.md">日本語</a>
</p>

<p align="center">
  <img src="design/readme-logo.png" width="88" alt="화면에 몬스터볼이 떠 있는 차콜색 포켓타임 게임기">
</p>

<h1 align="center">Pocket Time · 포켓타임</h1>

<p align="center">
  <a href="https://github.com/h0ng95/pocket-time/releases/latest"><img src="https://img.shields.io/github/v/release/h0ng95/pocket-time?label=Release&amp;color=6356ce" alt="최신 릴리스"></a>
  <a href="https://github.com/h0ng95/pocket-time/releases"><img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Fh0ng95%2Fpocket-time%2Fbadges%2Fdownloads.json" alt="모든 버전의 Windows·macOS 설치 파일 누적 다운로드 수"></a>
  <a href="https://github.com/h0ng95/pocket-time/stargazers"><img src="https://img.shields.io/github/stars/h0ng95/pocket-time?style=flat&amp;label=Stars&amp;color=ad6200" alt="GitHub 스타 수"></a>
</p>

<p align="center">
  <strong>내가 집중하는 동안, 파트너는 바탕화면에서 탐험을 떠나요.</strong>
</p>

<p align="center">
  포켓몬을 사랑하는 한 사람으로서, 일하는 동안에도 파트너와 함께하고 싶어 포켓타임을 만들었어요.<br>
  포켓타임은 <strong>수익을 목적으로 하지 않는 비공식 팬 게임</strong>이에요. 누구나 무료로 즐길 수 있어요.
</p>

<p align="center">
  <strong><a href="https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-windows-x64.exe">Windows x64 다운로드</a></strong>
  &nbsp;·&nbsp; <strong><a href="https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-macos.dmg">macOS DMG 다운로드</a></strong>
  &nbsp;·&nbsp; <a href="https://github.com/h0ng95/pocket-time/releases/tag/v0.4.5">v0.4.5 릴리스 노트</a>
</p>

<p align="center">
  <a href="#시작하기">설치 방법</a> ·
  <a href="#둘러보기">둘러보기</a> ·
  <a href="#탐험-중-ai-경험치">AI 경험치</a> ·
  <a href="#기여하기">기여하기</a> ·
  <a href="docs/PLAY.md">플레이 가이드</a> ·
  <a href="docs/DEVELOPMENT.md">개발 가이드</a> ·
  <a href="ROADMAP.md">로드맵</a>
</p>

![25분 탐험 예시. 게임기가 숨겨지고 바탕화면의 엘리게이가 남은 시간을 보여 줍니다. 탐험을 마치면 레벨과 보상을 확인합니다.](design/screens/pocket-time.gif)

포켓타임은 **집중한 시간만큼 포켓몬을 키우는 데스크톱 타이머**예요. 일할 때는 게임기를 접어 두고, 쉬는 시간에 모아 둔 조우권으로 야생 포켓몬을 만나세요. 자리를 비운 사이에 포획 기회를 놓칠 일은 없어요.

**한국어·영어·일본어를 지원해요.** 처음에는 컴퓨터의 언어 설정을 따르고, 지원하는 언어가 없으면 영어로 열려요. [첫 파트너 선택 화면](design/screens/starter.png)이나 [설정](design/screens/settings.png)에서 지구본 버튼으로 바꾸면 이 기기에 선택한 언어가 저장돼요.

[게임기 화면](design/screens/home.png)의 탭은 홈·상점·파티·도감·배틀·센터 여섯 개예요. 설정은 오른쪽 위 **톱니바퀴**나 본체의 **SELECT** 버튼으로 열어요.

## 시작하기

운영체제에 맞는 설치 파일을 받으세요. Flutter나 개발 도구는 필요 없어요.

**v0.4.5에서 달라진 점**

- 탐험하며 전설 26종과 환상 9종의 단서를 모을 수 있어요. **도감 → 전설 단서**에서 필요한 장소와 동행 조건, 남은 시간을 확인하세요.
- 조건을 채우면 원하는 때에 도전할 수 있어요. 특별 조우마다 배경이 다르고, 첫 도전 때는 짧은 등장 연출도 볼 수 있어요. 가이오가와 그란돈처럼 몸집이 큰 포켓몬은 배틀 화면에서 더 크게 보여요.
- 이미 열어 둔 조우 기회와 재도전 기록은 그대로 이어져요. [35종별 해금 조건 보기](docs/LEGENDARY_QUESTS.md)

**v0.3.0 이하를 쓰고 있다면** 아래 방법으로 v0.4.5를 한 번 직접 설치해 주세요. 기존 게임 기록은 그대로 이어져요.

**v0.4.0 이상**에서는 [설정 → 업데이트](docs/PLAY.md#설치와-업데이트)에서 **지금 확인**을 누르면 돼요. 새 버전이 있으면 탐험이나 배틀을 마친 뒤 **업데이트 후 재실행**을 선택하세요. 게임 기록을 백업하고 업데이트 파일을 검증한 뒤 설치해요.

앱을 열 때와 이후 6시간마다 자동으로 새 버전을 확인해요. 오프라인에서도 탐험과 저장은 계속돼요.

### Windows x64

1. [PocketTime-0.4.5-windows-x64.exe](https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-windows-x64.exe)를 내려받으세요.
2. 받은 파일을 실행해 설치를 마치세요. 현재 Windows 사용자에게만 설치돼요.
3. 시작 메뉴에서 **Pocket Time**을 열고 첫 파트너를 고르세요.

**직접 업데이트할 때**는 [게임 기록을 백업](docs/PLAY.md#백업과-복원)한 뒤 작업 표시줄의 트레이에서 몬스터볼을 우클릭해 **앱 종료**를 선택하세요. 창의 ×를 누르면 트레이에 남아 있어요. 기존 앱을 지우지 않고 새 설치 파일을 실행하면 돼요.

Windows 설치 파일에는 코드 서명이 없어요.

### macOS

Apple Silicon과 Intel Mac 모두 같은 DMG를 사용해요. Apple Silicon의 macOS 26에서 실행을 확인했어요. 앱의 최소 버전은 macOS 12로 설정돼 있지만, 포함된 프레임워크 하나가 macOS 13을 지정해 **macOS 12에서의 동작은 아직 확인하지 못했어요.**

1. [PocketTime-0.4.5-macos.dmg](https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-macos.dmg)를 내려받아 여세요.
2. **Pocket Time**을 **Applications(응용 프로그램)** 폴더로 드래그하세요.
3. Finder에서 Pocket Time 디스크를 꺼낸 뒤 응용 프로그램 폴더에서 **Pocket Time**을 여세요.

**직접 업데이트할 때**는 [게임 기록을 백업](docs/PLAY.md#백업과-복원)하고 메뉴 막대의 발바닥 아이콘에서 **앱 종료**를 선택한 뒤 기존 앱을 교체하세요.

두 설치 파일의 SHA-256 값은 [릴리스 노트](https://github.com/h0ng95/pocket-time/releases/tag/v0.4.5)에 있어요. [다운로드한 파일과 비교하는 방법](docs/PLAY.md#설치와-업데이트)도 확인할 수 있어요.

#### 처음 실행할 때 ‘Pocket Time을 열지 않음’이 뜨면

현재 Mac 버전은 Apple Developer ID로 서명하지 않았고 Apple 공증도 받지 않았어요. 그래서 처음 열 때 macOS가 앱에 악성 코드가 없는지 확인할 수 없다는 경고를 표시할 수 있어요.

이 프로젝트의 GitHub 릴리스에서 직접 받은 DMG이고 SHA-256 값이 일치하며 출처를 신뢰할 때만 아래 절차를 따르세요. **앱이 손상됐거나 Mac을 손상시킨다는 경고가 뜨면 열지 마세요.**

1. 경고창에서 **완료**를 눌러 창을 닫으세요.
2. Apple 메뉴()에서 **시스템 설정 → 개인정보 보호 및 보안**을 열고 아래로 내려 **Pocket Time** 옆의 **그래도 열기**를 누르세요. macOS 12에서는 **시스템 환경설정 → 보안 및 개인 정보 보호 → 일반 → 확인 없이 열기**를 선택하세요.
3. 요청이 뜨면 Mac 로그인 암호로 인증하고 **열기**를 선택하세요. 다음부터는 응용 프로그램 폴더에서 **Pocket Time**을 바로 열 수 있어요.

버튼은 앱을 열려고 시도한 뒤 약 1시간 동안 표시돼요. 보이지 않으면 **Pocket Time**을 다시 열어 본 뒤 설정을 확인하세요. [Apple의 앱 열기 안내](https://support.apple.com/ko-kr/102445)

**터미널로 허용하기(선택)**

위 설정에서 이미 열었다면 이 단계는 건너뛰세요. 아래 명령은 설치한 **Pocket Time**의 다운로드 격리 표시를 지워 macOS의 첫 실행 보안 검사를 건너뛸 수 있어요. **출처를 신뢰하고 DMG의 SHA-256 값이 릴리스 노트와 일치할 때만** 터미널에서 실행하세요.

```sh
xattr -d com.apple.quarantine "/Applications/Pocket Time.app"
```

명령이 완료되면 응용 프로그램 폴더에서 **Pocket Time**을 다시 여세요.

## 첫 탐험은 이렇게

1. **파트너를 골라요.** 관동·성도·호연·신오 중 원하는 지방에서 시작해요. 다른 지방으로 이동해도 파티는 함께 가요.
2. **집중할 시간을 정해요.** 홈에서 5~120분을 선택하고 **탐험 시작**을 누르면 게임기가 숨겨져요. 기본은 25분이에요.
3. **느낌표가 뜨면 파트너를 눌러요.** 탐험 결과에서 경험치와 친밀도, 새로 배울 기술을 확인해요.
4. **한숨 돌릴 때 배틀을 열어요.** 첫 야생 조우는 무료예요. 이후에는 탐험 20분마다 한 장씩 모은 조우권으로 만날 수 있어요.

## 둘러보기

<table>
  <tr>
    <td width="42%" align="center">
      <img src="design/screens/exploring.png" width="252" alt="남은 시간과 계속 탐험, 일시 정지하고 열기 버튼이 있는 탐험 창">
    </td>
    <td width="58%" valign="middle">
      <h3>일하는 동안에는 조용히</h3>
      <p>파트너 위에 마우스를 0.5초간 올려 두면 머리 위 말풍선에 남은 시간이 보여요. 클릭하면 작은 탐험 창이 열려요. <strong>계속 탐험</strong>을 누르면 다시 작업으로 돌아갈 수 있어요.</p>
      <p>잠깐 다른 일을 해야 한다면 <strong>일시 정지하고 열기</strong>를 눌러요. 타이머와 보상 적립이 함께 멈춰요.</p>
      <a href="docs/PLAY.md#바탕화면-파트너와-트레이">파트너 숨기기와 위치 고정</a>
    </td>
  </tr>
  <tr>
    <td valign="middle">
      <h3>같은 25분, 각자의 성장</h3>
      <p>파티를 그대로 두고 25분을 마치면 파트너는 기본 경험치 <strong>4,050</strong>, 다른 멤버는 각각 <strong>2,700</strong>을 얻어요. 누가 레벨을 올렸고 다음 진화까지 얼마나 남았는지 한 마리씩 살펴보세요.</p>
      <p>Codex나 Claude Code를 쓰나요? <a href="#탐험-중-ai-경험치">AI 경험치</a>를 켜면 탐험 중 사용량에 따라 경험치를 최대 <strong>50%</strong> 더 받아요.</p>
      <a href="design/screens/level_up.png">레벨업</a> · <a href="design/screens/move_lesson.png">기술 교체</a> · <a href="docs/PLAY.md#혼자서-진화하기">진화 조건</a>
    </td>
    <td align="center">
      <img src="design/screens/party_growth.png" width="252" alt="엘리게이와 에이팜의 경험치, 친밀도, 다음 진화 조건을 보여 주는 파티 성장 기록">
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="design/screens/ball_throw.png" width="210" alt="엘리게이와 배틀 중인 레벨 13 부우부에게 던진 하이퍼볼이 흔들리는 모습">
    </td>
    <td valign="middle">
      <h3>쉬는 시간엔 한 턴씩</h3>
      <p>상대의 HP를 낮추고 볼마다 다른 포획 확률을 확인하세요. 잡은 친구는 만났을 때의 레벨로 합류해요. 파티가 여섯 마리라면 보관함에서 기다려요.</p>
      <p>관장전에는 조우권이 들지 않아요. 배지를 얻으면 그 지방에 새 탐험 구역이 열려요.</p>
      <a href="design/screens/catch_report.png">첫 도감 등록</a> · <a href="docs/GYMS.md">관장별 출전 명단</a>
    </td>
  </tr>
</table>

**네 지방에 걸쳐 36개 구역을 탐험하고, 도감 493종과 배지 32개를 모아 보세요.** [전체 화면 모음](design/screens/README.md)에서 도감, 센터, 상점과 체육관도 둘러볼 수 있어요.

도감과 보관함에서는 화면 언어와 관계없이 이름이나 타입을 검색할 수 있어요. 예를 들어 한 번 만난 엘리게이는 **엘리게이**, **Croconaw**, **アリゲイツ**, **ありげいつ** 중 어느 이름으로도 찾을 수 있어요.

## 탐험 중 AI 경험치

[설정 → AI 경험치](design/screens/ai_settings.png)에서 Codex와 Claude Code 중 쓰는 도구를 연결하세요. 두 도구 모두 처음에는 꺼져 있어요. 탐험 중에는 게임기를 숨겨도 **10초마다** 사용량이 갱신돼요.

<table>
  <tr>
    <th width="44%">파트너에 마우스를 올리면</th>
    <th width="56%">파트너를 클릭하면</th>
  </tr>
  <tr>
    <td align="center" valign="middle">
      <img src="design/screens/ai_hover.png" width="150" alt="남은 시간 18분 30초, 누적 7,500토큰, 예상 보너스 30%를 보여 주는 바탕화면 파트너">
      <p>남은 시간과 누적 토큰, 예상 보너스를 바로 확인해요.</p>
    </td>
    <td align="center" valign="middle">
      <img src="design/screens/ai_exploring.png" width="252" alt="Codex 5,000토큰과 Claude Code 2,500토큰, 40%까지 남은 2,500토큰을 보여 주는 탐험 창">
      <p>탐험을 멈추지 않고 도구별 사용량과 다음 보너스까지 남은 토큰을 확인해요.</p>
    </td>
  </tr>
</table>

25분 탐험에서 위처럼 **7,500토큰**을 썼다면 **30% 보너스**를 받을 수 있어요. 2,500토큰을 더 쓰면 40%가 되고, 총 30,000토큰부터는 `MAX +50%`가 표시돼요. 기준은 설정한 탐험 시간에 비례해요.

캐시와 일시 정지 중 사용량은 제외하고, [탐험 완료 시](design/screens/ai_result.png) 한 번만 경험치를 지급해요. 연결한 도구의 로그는 이 기기에서만 읽고 대화나 코드를 저장하거나 전송하지 않아요. [집계 방식과 보너스 계산 예시](docs/PLAY.md#ai-경험치)

## 기여하기

포켓타임을 함께 만들어 가요. 탐험 중 발견한 버그, 어색한 번역, 실제 게임과 다른 기술 정보도 알려 주세요. 새 AI 도구 연동처럼 큰 변경은 먼저 이슈에서 이야기해요.

[버그 제보](https://github.com/h0ng95/pocket-time/issues/new?template=bug.yml) · [기능 제안](https://github.com/h0ng95/pocket-time/issues/new?template=feature.yml) · [기여 가이드](CONTRIBUTING.ko.md)

이슈와 PR은 공개돼요. 실제 AI 로그, 대화, 게임 저장 파일, 개인·회사 정보는 올리지 마세요.

## 소스에서 직접 실행

개발용으로 실행하려면 Git과 FVM을 준비하고 아래 명령으로 프로젝트와 필요한 패키지를 받아 주세요.

```sh
git clone https://github.com/h0ng95/pocket-time.git
cd pocket-time
fvm install 3.50.1
fvm flutter pub get
```

프로젝트 폴더에서 운영체제에 맞는 명령으로 실행하세요. 도트와 게임 데이터는 저장소에 들어 있어요.

| 운영체제 | 준비할 도구 | 실행 명령 |
| --- | --- | --- |
| Windows | Visual Studio의 C++ 데스크톱 개발 도구 | `fvm flutter run -d windows` |
| macOS | Xcode | `fvm flutter run -d macos` |

[빌드와 테스트](docs/DEVELOPMENT.md#실행과-검사) · [Windows 설치 파일과 macOS DMG 만들기](packaging/README.md) · [설치와 업데이트](docs/PLAY.md#설치와-업데이트)

## 자주 묻는 질문

<details>
<summary><strong>게임기를 닫으면 탐험도 끝나나요?</strong></summary>

창 오른쪽 위의 <kbd>×</kbd>를 누르면 창만 숨겨지고 탐험은 계속돼요. 앱을 완전히 종료해도 다음 실행 때 남아 있던 시간까지만 계산해요. 일시 정지해 둔 탐험은 정지 상태를 유지해요.

</details>

<details>
<summary><strong>오늘 집중한 시간은 어디서 보나요?</strong></summary>

[홈](design/screens/home.png)에서 오늘 목표와 최근 7일 기록을 볼 수 있어요. 완료한 탐험만 마친 날에 합산해요. **오늘 목표**를 누르면 [하루 목표](design/screens/focus_goal.png)를 바꿀 수 있어요. 기본 목표는 25분씩 네 번, 총 100분이에요.

</details>

<details>
<summary><strong>다른 컴퓨터로 옮기려면 어떻게 하나요?</strong></summary>

게임 기록은 사용 중인 컴퓨터에 저장돼요. **설정 → 백업 · 복원 → 폴더에 백업 저장**으로 만든 `.ptbackup` 파일을 새 컴퓨터로 옮기고 **파일에서 복원**을 선택하세요. [백업에 포함되는 항목과 복원 방법](docs/PLAY.md#백업과-복원)을 먼저 확인하세요.

</details>

<details>
<summary><strong>파트너를 직접 그린 도트로 바꿀 수 있나요?</strong></summary>

**설정 → 도트 관리**에서 PNG 한 장을 고르거나 폴더째 가져오세요. [파일 이름과 크기 안내](docs/PLAY.md#내-도트-사용하기)에 일반·이로치 모습과 파티 아이콘을 구분하는 방법이 있어요.

</details>

---

## 라이선스 및 저작권

포켓타임은 포켓몬을 사랑하는 팬이 만든 비공식·비영리 팬 게임입니다.

직접 작성한 코드와 문서에는 [포켓타임 비상업용 라이선스](LICENSE)가 적용됩니다. 비상업적 수정·공유·기여와 직장에서 개인이 집중 타이머로 쓰는 것은 허용합니다. 판매, 광고 수익화, 상용 제품·서비스 탑재, 조직 차원의 사내 배포는 허용하지 않습니다.

이 라이선스는 포켓몬 자료와 외부 라이브러리에 적용되지 않습니다.

포켓몬의 명칭, 캐릭터, 도트 이미지 및 관련 지식재산권은 Nintendo, GAME FREAK, Creatures, The Pokémon Company 등 각 권리자에게 귀속됩니다.

[기획 배경](PLAN.md#주요-결정과-이유) · [데이터 출처](docs/DEVELOPMENT.md#데이터-출처와-재생성) · [기본 도트와 도감](docs/PLAY.md#기본-도트와-도감)
