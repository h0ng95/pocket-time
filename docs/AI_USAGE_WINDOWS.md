# Windows에서 AI 경험치가 0%에 머무는 문제

**기준 버전** [v0.4.3](https://github.com/h0ng95/pocket-time/tree/v0.4.3) · **상태** 재현 완료, 수정 전 · **목표** 다음 패치 후보

> **집에서 이어서 할 일**
> 아래 테스트를 `test/ai_usage_test.dart`에 추가해 실패를 확인한다. 파일 수정 시각이 그대로여도 탐험 중 새로 기록된 사용량을 읽도록 수정한다. 수정 후에는 미리보기와 완료 정산을 모두 검증한다. 사용자가 Codex를 재시작하거나 새 채팅을 열 필요가 없어야 한다.

## 확인된 현상

Windows 사용자 한 명은 기존 채팅과 새 채팅 모두 이틀 동안 보너스가 0%였다. 같은 로그에서 파일 수정 시각 조건만 제거하자 90,989토큰이 집계됐고, 수정 빌드에서도 수치가 올랐다고 제보했다. 다른 Windows PC와 macOS에서는 기존 버전도 정상 작동했다.

[Microsoft의 파일 시각 설명](https://learn.microsoft.com/en-us/windows/win32/sysinfo/file-times)에 따르면 Windows에서 쓰기용 파일 핸들이 모두 닫히기 전에는 마지막 수정 시각이 최신 쓰기 내역을 반영하지 않을 수 있다. 제보 PC에서 각 파일의 시각이 왜 늦게 갱신됐는지는 확인하지 못했다. **오래된 수정 시각만으로 유효한 기록을 버리는 코드의 문제**는 재현했다.

### 25분 탐험 대조 결과

macOS에서 합성한 Codex JSONL 파일에 탐험 전 12,345토큰과 탐험 중 90,989토큰을 기록했다. 파일의 마지막 수정 시각은 탐험 시작 60초 전으로 설정했다. 실제 대화나 사용자의 로그는 쓰지 않았다.

| 조건 | 미리보기 | 완료 보너스 | 파트너 총 경험치 |
| --- | ---: | ---: | ---: |
| v0.4.3, 수정 시각 유지 | 0토큰 | 0% | 4,050 |
| 같은 내용, 수정 시각 정상 갱신 | 90,989토큰 | 50% | 6,075 |
| 수정 시각 유지, 필터만 제거한 대조군 | 90,989토큰 | 50% | 6,075 |

25분의 상한은 30,000토큰이다. 90,989토큰은 재현 입력값이다. 탐험 시간에 따른 [기존 보너스 계산식](../lib/ai_usage.dart)은 유지한다.

## 먼저 볼 코드

| 위치 | 확인할 동작 |
| --- | --- |
| [ai_logs.dart 112~160행](https://github.com/h0ng95/pocket-time/blob/v0.4.3/lib/ai_logs.dart#L112-L160) | `_collect`가 123행에서 `stat.modified`가 탐험 시작보다 이른 파일을 제외한다. 앞에서 `found = true`로 설정하므로 파일을 모두 건너뛰어도 정상 0토큰처럼 보일 수 있다. |
| [ai_logs.dart 185~350행](../lib/ai_logs.dart#L185-L350) | `_Cursor`와 `_readFile`이 이미 증분 읽기를 지원한다. `_UsageCounter.line`이 각 행의 시각과 활성 구간을 검사한다. 파일별 직전 누적값과 중복 제거 로직을 보존한다. |
| [ai_settings.dart](../lib/ai_settings.dart#L8-L60) · [main.dart](../lib/main.dart#L289-L301) | 미리보기는 10초마다 `AiMonitor.poll`을 호출한다. 완료 시 `finishAi`가 캐시 없이 `readAiUsage`를 다시 호출한다. 폴더 연결 표시는 디렉터리의 존재만 확인한다. |
| [game.dart](../lib/game.dart#L444-L457) · [exploration_rewards.dart](../lib/exploration_rewards.dart#L123-L145) | `settleAi`가 사용 구간을 소진하고 추가 경험치를 한 번만 지급한다. 정산 뒤 파일 시각이 바뀌어도 자동 소급되지 않는다. |

## 권장 수정 순서

1. **파일 선택과 보상 판정을 분리한다.** 수정 시각은 읽기 우선순위에만 활용한다. 파일이 커졌거나 새로 발견됐다면 수정 시각과 무관하게 확인한다. 보상 대상은 각 JSONL 행의 UTC 시각이 도구별 활성 구간 `[시작, 종료)`에 속하는지로 결정한다. 일시 정지 중과 종료 시각부터는 제외한다.
2. **탐험 시작과 첫 조회 사이의 공백을 막는다.** [탐험 시작](../lib/main.dart#L594-L608) 시 파일별 기준 위치를 메모리에 준비한다. 첫 조회가 10초 뒤에 이루어질 때 그 시점의 파일 끝을 시작 위치로 잡으면 첫 10초를 잃는다. 시작 위치를 제때 확보하지 못한 파일은 앞쪽으로 거슬러 올라가 해당 구간과 직전 누적값을 복원한다.
3. **기존 읽기 위치를 재사용한다.** 끝나지 않은 줄, 다음 조회에서 다시 볼 행, Codex 누적값의 직전 기록과 Claude 요청 ID 중복 처리를 유지한다. 파일 축소·교체 시에는 이전 위치를 재사용하지 않는다. 파일이 같은 크기로 교체되는 경우도 검사한다.
4. **완료 시 마지막 기록까지 집계한다.** 마지막 미리보기 이후 추가분도 읽는다. 미리보기 실행 여부와 무관하게 동일한 결과가 나와야 한다. 앱 재시작·일시 정지로 메모리 상태가 없으면 저장된 `aiWindows`를 기준으로 복구한다. 완료 시점의 파일 끝으로 새 기준을 잡지 않는다.
5. **대용량 폴더를 검증한다.** 필터 삭제만으로 끝내면 과거 로그 전체를 읽다가 도구당 3.2초 또는 전체 8초 제한에 걸릴 수 있다. 변경 파일을 먼저 읽고, 시간 초과·접근 실패와 실제 사용량 0을 구분한다. 원문, 코드, 파일 경로, 요청 ID를 진단 로그나 백업에 추가하지 않는다.

## 바로 실행할 회귀 테스트

[기존 테스트 파일](../test/ai_usage_test.dart)의 `main()` 안에 아래 블록을 추가한다. 같은 파일의 `logs()`와 `codex()`를 사용한다. 이 문서에는 테스트 예시만 포함되어 있다.

```dart
test('stale mtime counts active Codex tokens exactly once', () async {
  const t = 1700000000;
  final root = logs();
  final folders = {AiTool.codex: root.path};
  final file = File(path.join(root.path, 'rollout-test.jsonl'));
  final old = DateTime.fromMillisecondsSinceEpoch((t - 60) * 1000, isUtc: true);
  file.writeAsStringSync('${codex(t - 90, 12345, total: 12345)}\n');
  file.setLastModifiedSync(old);

  final g = Game(t)..start(0, 0)..aiTools = 1..startExploration();
  final monitor = AiMonitor(folders);
  g.tick(t + 10);
  await monitor.poll(g.rewards.aiWindows);
  expect(monitor.current!.total, 0);

  file.writeAsStringSync('${codex(t + 14, 90989, total: 103334)}\n',
      mode: FileMode.append);
  file.setLastModifiedSync(old);
  for (final delta in [20, 30]) {
    g.tick(t + delta);
    await monitor.poll(g.rewards.aiWindows);
    expect(monitor.current!.codex, 90989);
  }

  g.tick(t + 1500);
  final usage = await readAiUsage(folders, g.rewards.aiWindows);
  expect(usage.codex, 90989);
  expect(g.settleAi(usage), isTrue);
  expect(g.settleAi(usage), isFalse);
  expect(g.rewards.partnerXp, 6075);
});
```

저장소 루트에서 [개발 가이드](DEVELOPMENT.md)에 맞춰 실행한다.

```sh
fvm flutter pub get
fvm flutter test test/ai_usage_test.dart --plain-name "stale mtime"
fvm flutter test test/ai_usage_test.dart
fvm flutter analyze
fvm flutter test
```

위 단일 테스트는 원본에서 첫 추가분이 0으로 읽혀 실패했고, 수정 시각 조건만 제거한 임시 사본에서 통과했다. 전체 테스트와 Windows 실기 검증은 수정 후 진행한다.

## 완료 체크리스트

- [ ] Windows에서 Codex를 켜둔 채 5분 탐험을 시작한다. 기존 채팅과 새 채팅에서 각각 응답을 완료하고, 로그 기록 후 다음 조회에서 토큰 수가 증가하는지 확인한다. 완료 화면의 도구별 토큰과 추가 경험치도 확인한다.
- [ ] 시작 5초 뒤와 종료 1초 전에 쓴 기록은 포함하고, 시작 전·일시 정지 중·종료 시각의 기록은 제외한다. 같은 로그를 반복 조회해도 합계가 늘지 않는다.
- [ ] 미리보기 없이 완료, 탐험 도중 앱 재실행, 일시 정지 후 재개, 폴더 변경, 로그 교체와 부분 기록을 각각 확인한다. 이미 지급한 보너스는 다시 지급하지 않는다.
- [ ] Claude Code에도 오래된 수정 시각 테스트를 추가한다. 두 도구 동시 사용과 한쪽 폴더 접근 실패를 확인하고 macOS에서도 정상 집계를 검증한다.
- [ ] 대용량 과거 로그와 작은 활성 로그를 섞어 첫 조회·반복 조회·정산의 처리 시간과 읽은 바이트 수를 확인한다. 매번 과거 파일 전체를 다시 읽지 않는다.
