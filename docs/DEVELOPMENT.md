# 포켓타임 개발 가이드

[포켓타임 소개](../README.ko.md) · [플레이 가이드](PLAY.md) · [설치 파일 만들기](../packaging/README.md) · [로드맵](../ROADMAP.md)

## 실행과 검사

FVM과 Flutter 3.50.1을 사용한다. macOS에서는 Xcode, Windows에서는 Visual Studio의 C++ 데스크톱 개발 도구가 필요하다.

```sh
fvm flutter pub get
fvm flutter analyze
fvm flutter test
```

| 호스트 | 개발 실행 | 릴리스 빌드 |
| --- | --- | --- |
| macOS | `fvm flutter run -d macos` | `fvm flutter build macos` |
| Windows | `fvm flutter run -d windows` | `fvm flutter build windows` |

[아이콘 생성 도구](../tools/generate_app_icons.dart)를 수정했다면 프로젝트 루트에서 `fvm flutter test tools/generate_app_icons.dart`를 실행한다. Windows 앱·트레이·설치 프로그램용 ICO와 macOS 앱 아이콘에는 몬스터볼만 그린다. [README 로고](../design/readme-logo.png)는 차콜색 게임기 화면에 몬스터볼이 들어간 별도 이미지다.

Windows에서 아래 명령은 게임 저장 파일을 열지 않고 별도 창으로 투명 영역과 드래그, 고정, 크기 변경, 트레이 복귀를 검사한다. Visual Studio 개발자 PowerShell에서 실행한다.

```powershell
fvm flutter build windows --debug
cmake --build build/windows/x64 --config Debug --target desktop_partner_test
.\build\windows\x64\runner\Debug\desktop_partner_test.exe
```

## 표시 언어와 번역

- [언어 설정](../lib/language_settings.dart)은 첫 파트너 선택 화면과 설정에서 열 수 있다. 시스템 언어 목록에서 처음 지원하는 언어를 쓰며, 한국어·영어·일본어가 모두 없으면 영어로 표시한다. 직접 고른 언어는 기기별 SQLite 설정에 저장하며 게임 백업에는 넣지 않는다.
- [화면 문구](../lib/messages.dart)는 `tr('한국어 원문', [값])`으로 표시한다. 번역할 때 `{0}`, `{1}`의 순서를 바꿀 수 있다. 도감 이름과 타입에는 [`term()`](../lib/i18n.dart)을 사용한다. 예를 들어 영어에서 `tr('독')`은 상태 이상을 뜻하는 Poisoned, `term('독')`은 타입을 뜻하는 Poison이다. 전투 계산과 저장에는 기존 키를 유지한다.
- [영어·일본어 명칭](../lib/localized_names.dart)을 다시 만들려면 아래 PokéAPI CSV 중 `pokemon_species_names`, `move_names`, `ability_names`, `nature_names`, `type_names`, `region_names`, `item_names` 파일을 `.cache/dex/`에 넣고 [`python3 tools/localized_names.py`](../tools/localized_names.py)를 실행한다. 앱 실행 중에는 외부 번역 서비스를 호출하지 않는다.
- `fvm flutter test test/language_test.dart`로 번역 인자, 언어 변경, 검색, 저장 호환성, 주요 화면과 바탕화면 메뉴에 전달하는 문구를 검사한다.

## 게임과 저장 구조

- `lib/game.dart`에 탐험, 파티, 전투, 도감, 진화와 재도전 규칙이 있다. 앱을 종료했다가 열면 실행 중이던 탐험의 남은 시간까지만 반영한다.
- [바탕화면 연동](../lib/desktop.dart)은 파트너와 말풍선을 별도 창에 그린다. 파트너 창은 168×152 논리 픽셀이고, 내장 도트는 160×120 영역에 원본의 4배로 표시한다. 두 창 모두 2배 해상도의 RGBA를 전송한다. [Windows](../windows/runner/desktop_partner.cpp)와 [macOS](../macos/Runner/DesktopPartner.swift)는 336픽셀 너비를 기준으로 그리며 이전 창의 위치 설정을 보정한다. 저장 버전은 7을 유지하고 위치·크기·숨김·고정은 별도 설정으로 저장한다.
- [AI 사용량 집계](../lib/ai_logs.dart)는 탐험 시작 시 파일별 읽기 위치를 준비하고 10초마다 별도 isolate에서 추가 기록을 읽는다. 파트너와 탐험 창은 미리보기 한 건을 공유한다. Windows에서는 열린 파일의 수정 시각이 늦게 갱신될 수 있어, 각 행의 UTC 시각이 해당 도구의 활성 구간 `[시작, 종료)`에 속하는지로 집계한다.
  - 파일별 위치, 교체 감지용 해시와 중복 확인 정보는 메모리에만 둔다. 정지·복원 시 미리보기를 버린다. 완료 시 저장된 구간을 기준으로 로그 끝에서 탐험 직전 기록까지 거슬러 올라가 마지막 조회 이후의 사용량까지 정산하고 [보너스](../lib/ai_usage.dart)를 한 번 지급한다.
  - 도구당 3.2초, 전체 8초의 제한을 유지한다. 시간 초과나 접근 실패는 `AiUsage.unavailable`에 표시한다. [회귀 테스트](../test/ai_usage_test.dart)는 임시 폴더에 만든 합성 로그만 사용한다.
- `lib/storage.dart`에서 진행 상태와 도트를 SQLite에 따로 저장한다. PNG를 검사한 뒤 일괄 반영하며 최근 사용한 이미지 32장의 원본 바이트를 메모리에 보관한다.
- `lib/main.dart`, `lib/dashboard.dart`, `lib/screens.dart`, `lib/collection.dart`, `lib/images.dart`에서 게임 화면과 도트 관리를 제공한다. `lib/sprite.dart`는 원본 파일을 변경하지 않고 외곽과 연결된 흰 배경을 화면에서 가린다. 윤곽 안쪽의 빈틈은 `lib/sprite_gaps.dart`에 기록한 좌표에서 이어지는 흰색만 투명하게 처리한다. 일반과 이로치에 같은 마스크를 원본 크기에서 적용한 뒤 확대한다. 직접 등록한 이미지에는 적용하지 않는다.

## 데이터 출처와 재생성

아래 절차는 데이터를 갱신할 때만 필요하다. 일반 빌드에는 저장소에 포함된 데이터와 이미지가 쓰인다.

- [기본 도트](PLAY.md#기본-도트와-도감)는 [Game Pixel Archive (211grims)](https://blog.naver.com/211grims)의 도안을 사용한다. [리아코](https://blog.naver.com/211grims/221144586505)와 [엘리게이](https://blog.naver.com/211grims/221144588423) 게시글에 따르면 공식 게임의 도트를 바탕으로 만든 도안이다. 제공받은 `211grims_Pokemon_Gen1-4.zip`에서 파일명 끝에 `s`가 붙은 기본 해상도 PNG 579장을 가져왔다.
- [PokéAPI 데이터](https://github.com/PokeAPI/pokeapi/tree/acf7a9d3a061c6865648e8dc6ce970ae664962fc/data/v2/csv)에서 가져온 한국어 이름·4세대 기본 타입·전설 및 환상 구분·진화 관계를 사용한다. 일반 야생 출현 종은 버전별 출현 기록에서 선정했다. 진화는 1~4세대 기본 모습 기준이며 추가 모습은 표시용이다.
- `lib/catalog.dart`와 `assets/partners/`는 빌드에 포함된다. 카탈로그 재생성 시 위 CSV 경로의 pokemon_species, pokemon_species_names, pokemon_types, pokemon_types_past, type_names CSV를 `.cache/dex/`에 놓고 `python3 tools/catalog.py <ZIP경로>`와 `fvm dart format lib/catalog.dart`를 실행한다. 이 과정은 일반 빌드에는 필요 없다.
- [기술](../lib/move_data.dart)과 [특성](../lib/ability_data.dart)은 같은 커밋의 CSV를 `.cache/dex/`에 두고 `python3 tools/moves.py`로 재생성한다. 필요한 파일은 `moves`, `move_changelog`, `move_names`, `move_flag_map`, `move_meta`, `move_meta_stat_changes`, `pokemon_moves`, `version_groups`, `type_names`, `type_efficacy`, `type_efficacy_past`, `pokemon`, `abilities`, `ability_names`, `pokemon_abilities`, `pokemon_abilities_past`의 각 `.csv`다. 플래티나 이후의 변경을 역순으로 되돌리고 4세대의 일반 특성 슬롯을 사용한다. [기술 테스트](../test/moves_test.dart)와 [배틀 테스트](../test/battle_test.dart)에서 확인한다.
- [야생 출현표](../lib/region_data.dart)는 같은 커밋의 `encounters.csv`, `encounter_slots.csv`, `locations.csv`, `location_areas.csv`, `pokemon_species.csv`, `pokemon_species_names.csv`를 `.cache/dex/`에 두고 `python3 tools/regions.py`로 검증하고 재생성한다. 출현표 문서와 원작 대조표도 함께 갱신된다. 일반 빌드와 플레이에는 CSV가 필요 없다.
- [진화 데이터](../lib/evolution_data.dart)는 같은 커밋의 `pokemon_species.csv`, `pokemon_evolution.csv`, `pokemon_moves.csv`, `item_names.csv`를 `.cache/dex/`에 두고 `python3 tools/evolutions.py`로 재생성한다. [진화 조건과 도구 처리](../lib/evolution.dart)는 [진화 테스트](../test/evolution_test.dart)에서 검증한다.
- [능력치 데이터](../lib/stat_data.dart)는 위와 같은 PokéAPI 커밋의 `pokemon_stats.csv`, `pokemon_stats_past.csv`, `natures.csv`, `nature_names.csv`를 `.cache/dex/`에 두고 `python3 tools/stats.py`로 재생성한다. 493종 기본 모습의 [종족값](https://bulbapedia.bulbagarden.net/wiki/List_of_Pok%C3%A9mon_by_base_stats_%28Generation_IV%29)과 [쓰러뜨렸을 때 주는 노력치](https://bulbapedia.bulbagarden.net/wiki/List_of_Pok%C3%A9mon_by_effort_value_yield_in_Generation_IV)를 4세대 자료와 대조했다. 과거 종족값은 해당 값이 적용된 마지막 세대를 기준으로 되돌린다. 노력치는 현재 표와 다른 야도킹의 특수방어만 과거 값 3을 사용한다.
- [포획 수치와 기술머신 호환 목록](../lib/item_data.dart)은 같은 커밋의 `pokemon_species.csv`, `pokemon_moves.csv`를 `.cache/dex/`에 두고 [`python3 tools/items.py`](../tools/items.py)로 재생성한다. [포획 판정과 도구](../lib/items.dart), [상점](../lib/shop_screens.dart)은 [포획·도구 테스트](../test/items_test.dart)에서 확인한다.

## 기능별 코드와 테스트

- [관장별 팀과 전술](../lib/gym_data.dart), [출전 및 보상 규칙](../lib/gyms.dart), [경기 화면](../lib/gym_screens.dart)은 [관장전 테스트](../test/gyms_test.dart)에서 확인한다.
- [도감 및 편성 규칙](../lib/collection_rules.dart), [세대·서식지 화면](../lib/dex_screens.dart), [보관함·비교·방생 화면](../lib/member_screens.dart)은 [수집 테스트](../test/collection_rules_test.dart)에서 확인한다.
- [백업 형식과 복원 처리](../lib/backup.dart)는 [파일·복원 테스트](../test/backup_test.dart)에서 검사한다. [성장 속도](../test/growth_test.dart)와 [관장전·첫 조우 결과](BALANCE.md)는 실제 게임 규칙으로 재현한다.
