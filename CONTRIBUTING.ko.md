# 포켓타임 기여 가이드

**한국어** · [English](CONTRIBUTING.md) · [日本語](CONTRIBUTING.ja.md) · [포켓타임 소개](README.ko.md)

버그를 재현해 주거나 번역 한 줄을 다듬는 것도 큰 도움이 돼요. 이슈와 풀 리퀘스트(PR)는 한국어, 영어, 일본어 중 편한 언어로 작성해 주세요.

## 코드 없이 참여하기

- [기존 이슈](https://github.com/h0ng95/pocket-time/issues)를 검색하고, 같은 문제가 있다면 재현 방법이나 다른 환경에서의 결과를 댓글로 남겨 주세요.
- [버그 제보](https://github.com/h0ng95/pocket-time/issues/new?template=bug.yml)에는 앱 버전, 운영체제, 표시 언어, 재현 순서와 기대한 결과를 적어 주세요. 포켓몬 정보가 다르다면 기준으로 삼은 게임 버전과 출처 링크도 유용해요.
- [기능 제안](https://github.com/h0ng95/pocket-time/issues/new?template=feature.yml)에는 언제 어떤 불편이 생겼는지 적어 주세요. 새 AI 도구, 경험치 규칙, 저장 형식처럼 영향이 큰 변경은 구현 전에 방향을 맞춰요.

**이슈와 PR은 공개됩니다.** AI 사용량 오류는 가상의 시간과 숫자로 재현해 주세요. 실제 로그, 대화, 소스 코드가 담긴 업무 자료, 키, 저장 파일이나 백업은 올리지 마세요. 화면을 첨부한다면 계정명과 폴더 경로도 가려 주세요.

## 첫 PR 보내기

1. [저장소를 포크](https://github.com/h0ng95/pocket-time/fork)한 다음 본인 포크를 복제하고 최신 `main`에서 작업 브랜치를 만드세요. 커밋 이메일을 숨기려면 첫 커밋 전에 [GitHub의 비공개 이메일 설정](https://docs.github.com/en/account-and-profile/how-tos/email-preferences/setting-your-commit-email-address)을 확인하세요.
2. 한 PR에 한 가지 변경을 담으세요. 번역은 [화면 문구](lib/messages.dart)의 `{0}`, `{1}` 같은 자리표시자를 유지하고 [번역 가이드](docs/DEVELOPMENT.md#표시-언어와-번역)를 참고하세요. AI 집계는 [테스트의 가상 기록](test/ai_usage_test.dart)을 예시로 쓰세요.
3. 코드 변경은 아래 검사와 관련 테스트로 확인하세요. 화면 변경은 세 언어에서 글자가 잘리지 않는지 확인하세요. 문서만 바꿨다면 링크와 렌더링을 확인하면 됩니다.
4. 작업 브랜치를 본인 포크에 푸시하고 `h0ng95/pocket-time`의 `main`으로 PR을 여세요. 수정 이유, 확인 방법과 결과, 관련 이슈를 적어 주세요. 처음 기여하면 자동 검사 실행에 관리자 승인이 필요할 수 있어요. 저장소 소유자 **@h0ng95**가 검토하고 병합합니다.

## 로컬 검사

프로젝트 루트에서 [FVM](https://fvm.app/)으로 [지정된 Flutter 버전](.fvmrc)을 사용하세요. [Windows와 macOS 실행 방법](README.ko.md#소스에서-직접-실행)도 참고하세요.

```sh
fvm install
fvm flutter pub get --enforce-lockfile
fvm flutter analyze --no-pub
fvm flutter test --no-pub
```

## 기여 조건

직접 작성했거나 제출할 권한이 있는 변경만 보내 주세요. 저작권은 기여자에게 남고, 제출한 코드와 문서 본문에는 [포켓타임 비상업용 라이선스](LICENSE)가 적용됩니다. 프로젝트와 다른 사용자는 이 조건에 따라 기여분을 수정하고 배포할 수 있습니다.

코드를 공유할 때는 라이선스와 저작권 표시를 유지하고 변경한 부분을 밝혀 주세요.

비상업적 수정·공유와 직장 내 개인 타이머 사용은 허용됩니다. 판매, 광고 수익화, 상용 제품·서비스 탑재, 조직의 내부 도입·배포는 허용되지 않습니다. 포켓몬 자료와 외부 라이브러리에는 각 권리자의 조건이 적용됩니다. 재배포 권한이 없는 이미지, 음원, 폰트, 데이터는 첨부하지 마세요.
