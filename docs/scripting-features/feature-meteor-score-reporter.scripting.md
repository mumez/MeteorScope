# Feature: [meteor-score 4/4] Package/project score listing and extraction of classes needing attention

## Goal

A Meteor score reporter (kanban issue 1796308486532-meteor-score-4-4-…): new package `MeteorScope-Reporter` with `MtMeteorScoreReporter` (filters `minScore:` default 10, `worst:`/`worst` default 20, `topPercent:`; ordering by score desc → class name → package name with `rank`; summary over all non-excluded classes; `asDictionary`, `reportJson` via STONJSON, CSV, `reportJsonTo:` / `reportCsvTo:`), the `MtMeteorScope` facade (class in Core, extension methods in Scorer and Reporter), Baseline `Reporter` group with `default` = Core + Scorer + Reporter, fixture package `MeteorScope-Tests-ReporterFixture` in the Tests group, tests `MtMeteorScoreReporterTest` / `MtMeteorScopeTest`, README usage example. All of `MeteorScope-Tests` passes.

- Generated unattended from the agreed spec on the kanban issue (`specLevel: clear`); no clarification was asked. The spec text (issue body verbatim, where `詳細仕様 (2026-12-11 合意)` wins) and codebase notes are held once in the `spec` variable and given unabridged to the design, implement, review and fix prompts.
- Percentiles follow simulate.py (`scores[min(n-1, int(p/100*n))]`), per the spec's instruction to match it.
- The survey memo and simulate.py live only in the main checkout (/home/mumez/git/MeteorScope/docs/internal-memo/), as noted in the codebase notes.
- Step timeouts: 1800 s for every step, 3600 s for the implement step.

## Orchestration Shape

sequential: design → implement (TDD) → review → fix → lint & finish, all via claude

## Working Directory

/home/mumez/git/MeteorScope.ab-1796308486532 (linked worktree, branch ab-1796308486532, PR base develop)

Design document: /home/mumez/git/MeteorScope.ab-1796308486532/docs/scripting-features/feature-meteor-score-reporter.design.md (inside the working directory)

## Script

````Smalltalk
| spec script |
spec := 'Kanban issue id: 1796308486532-meteor-score-4-4-パッケージ・プロジェクト単位のスコア一覧と要注意クラスの抽出
Agents may read the whole issue through the kanban-lo skill''s fetch-issue when they need more detail, but must NOT change the issue (status, content, or any field). The spec below wins over anything else they read there.

## Spec (the issue body, copied verbatim; the issue has no separate background section other than "背景" inside it. Several sections specify the feature: 仕様, 追記 (2026-12-08), I/F検討 and 詳細仕様 (2026-12-11 合意). Where they conflict, the latest wins: 詳細仕様 (2026-12-11 合意) overrides the earlier sections.)

メテオスコア実装の 4/4。パッケージやプロジェクト全体でスコアを計算し、要注意のクラスを示す。

## 背景
メテオスコアの目的は、リファクタリングの起点となるクラスをユーザ（やコーディングエージェント）に伝えること。大半のクラスは 0 点で、調査ではスコア ≥ 10 が全体の約 5%（Pharo 本体 4.9%、Soil/Seaside/Toplo は 2〜3.4%）。調査メモ `docs/internal-memo/meteor-score-survey-results.md`。

## 仕様
- 対象の指定: パッケージ 1 つ、パッケージ名のパターン（例 `''Soil*''`）、またはパッケージのコレクション。既存の `MtPackageMetrics` / `MtMetricsCollector` の流儀に合わせる
- 対象クラス: パッケージが定義するクラス（Trait と FFI 型クラスを除く）
- 結果:
  - クラスごとのスコア（スコアの降順）と内訳（3/4 の breakdown）
  - 要注意: スコア ≥ 10 のクラス。しきい値は変更可能（既定 10）
  - ワースト N 件（既定 20 など、引数で指定）
  - 集計: 対象クラス数、スコア 0 の割合、P50/P90/P95/P99、最大値
- エージェントが扱いやすい出力（例: STON か JSON にできる Dictionary）。SKILL / フックから `eval` で呼ぶ想定

## 完了条件
- `MeteorScope-Tests-PackageFixture` か新しいフィクスチャ用パッケージで、並び順・要注意の判定・ワースト N・集計をテスト
- フィクスチャ用パッケージを追加する場合は BaselineOfMeteorScope の Tests グループに登録する
- README に使い方の例を追加
- `MeteorScope-Tests` が全件パス

## 備考
- 3/4 に依存
- この後、エージェント向け SKILL / フックの設計に進む予定

## 追記 (2026-12-08)
- 対象の指定（`MtMeteorScorer packageNameMatches:` / `packages:` / `collector:`）とクラスごとの `classScorers` は 1796711561167 で実装済みの前提。4/4 は並べ替え・要注意・ワースト N・集計・出力を担当する（除外されたクラスは集計から外す）

## I/F検討

- MeteorScope-Reporterパッケージ
- MtMeteorScoreReporter を定義

```
reporter := MtMeteorScoreReporter on: aMeteorScorer.
(reporter worst: 20) reportJson. "jsonを返す"
reporter worst reportJsonTo: filePath. "jsonをfilePathに書き込む"
(reporter percentile: 95) reportCsv. "csvを返す"
```

- MtMeteorScope を Coreパッケージに追加 (facade)
- MeteorScope-Reporterパッケージに extension で ショートカットメソッドを追加

```
(MtMeteorScope packageNameMatches: ''Seaside-*'') reportJson. "内部でreporterを生成"

```

## 詳細仕様 (2026-12-11 合意)

### パッケージ構成
- `MeteorScope-Reporter`（Scorer に依存）に `MtMeteorScoreReporter`。Baseline に `Reporter` グループを追加し、`default` = Core + Scorer + Reporter
- `MtMeteorScope`: Core にクラス定義のみ（instVar `scorer`、メソッドなし）
  - Scorer の extension: class 側 `packageNameMatches:` / `packages:` / `collector:`、instance 側 `scorer`
  - Reporter の extension: `reporter`, `reportJson`, `reportJsonTo:`, `reportCsv`, `reportCsvTo:`
  - ファサードは既定の動作専用。設定を変えるときは `scope scorer` / `scope reporter` を使う

### 絞り込み (reporter)
- `minScore: n`: スコア n 以上。常に効く（既定値 10）。外すときは `minScore: 0`
- `worst: n`: 上位 n 件。引数なしの `worst` は 20
- `topPercent: p`: スコアが P(100-p) の値以上（同点はすべて含むので p% を超えることがある）
- 絞り込みは AND で重ねられ、各メッセージは新しい reporter（コピー）を返す
- 0 点のクラスはどの絞り込みでも一覧に出さない
- 並び順: スコアの降順 → クラス名 → パッケージ名の昇順。`rank` は 1 から振る連番

### 集計 (絞り込みに関係なく、除外されていない全クラスが対象)
- `classCount`, `zeroScoreRatio`, `p50`/`p90`/`p95`/`p99`（nearest-rank 法、0 点も含む。simulate.py と方式が違えばそちらに合わせる）, `max`
- `minScoreCount`: 母集団全体でスコアが minScore 以上の件数（worst / topPercent の影響を受けない）
- `excludedCount`, `excludedByReason`

### オブジェクト API
- `classScorers`（絞り込み・並べ替え済み）, `summary`, `asDictionary` を公開
- `reportJson` = `STONJSON toStringPretty: self asDictionary`（新しい依存は追加しない）

### JSON
- トップレベル: `target`（packages）/ `filters`（minScore, worst, topPercent）/ `rules`（name, unit, thresholds, weight）/ `summary` / `classes` / `excluded`
- `classes[]`: `rank`, `class`, `package`, `isExtension`, `score`, `breakdown`（points > 0 の項目のみ。ルール名をキーに、エントリの `asDictionary` の形）
- `excluded[]`: `class`, `package`, `reasons`
- Symbol は文字列に、points は小数第 1 位に丸める

### CSV
- 既定でヘッダーあり（`reportCsvWithoutHeader` は後で検討）
- 列: `rank, class, package, isExtension, score` の後に `defaultRules` の順でルールごとの points
- カンマ区切り、改行は LF、引用は RFC 4180 の方式、`true`/`false`、points は小数第 1 位に丸める

### ファイル出力
- `reportJsonTo:` / `reportCsvTo:` はパスの String と FileReference の両方を受け取り、UTF-8 で書き出し、既存ファイルは上書き

### テスト
- `MtMeteorScoreReporterTest`, `MtMeteorScopeTest` を `MeteorScope-Tests` に置く
- 新しいフィクスチャ用パッケージ `MeteorScope-Tests-ReporterFixture` を作って Tests グループに登録（既存の PackageFixture には手を入れない）
- README に使い方の例を追加

## Codebase notes (checked against the code; verify yourself, do not edit the spec to fit)

- The spec references `docs/internal-memo/meteor-score-survey-results.md` and `simulate.py`. They are NOT in this worktree; they exist (untracked/ignored) in the main checkout: /home/mumez/git/MeteorScope/docs/internal-memo/meteor-score-survey-results.md and /home/mumez/git/MeteorScope/docs/internal-memo/survey/simulate.py. Read them there; do not copy them into the worktree.
- Percentile method: simulate.py computes P{p} over the ascending-sorted scores as `scores[min(n - 1, int(p / 100 * n))]` (0-based index floor(p*n/100), clamped). That is NOT the textbook nearest-rank (ceil(p*n/100), 1-based). Per the spec ("simulate.py と方式が違えばそちらに合わせる"), match simulate.py, and document the formula in the class comment. topPercent: p uses the same percentile function with P(100-p).
- `MtMeteorScorer>>#classScorers` (src/MeteorScope-Scorer/MtMeteorScorer.class.st) answers one MtMeteorClassScorer per class result, including excluded ones (`isExcludedFromScore`, `exclusionReasons`) and extension parts (`isExtension`; extension scoring is on by default, so a class can appear once per package). The spec''s "Trait と FFI 型クラスを除く" is realized by the scorer''s exclusion; the 詳細仕様 sorts by class name then package name and has `isExtension` in classes[], so extension parts stay in the list and in the population. Excluded scorers go to `excluded[]` / `excludedCount` / `excludedByReason` and are left out of summary statistics.
- `MtMeteorClassScorer>>#breakdown` answers a Dictionary ruleName -> entry; `MtMeteorScoreEntry>>#asDictionary` exists (method entries add worstSelector, worstSide, otherMiddleOrHighRiskMethodsCount). `score` is the sum of points (Floats). `breakdown` recomputes each call, so the reporter should compute scores/breakdowns once per class scorer rather than repeatedly while sorting.
- Rounding points to one decimal: `roundTo: 0.1` yields Float artifacts like 0.30000000000000004 in JSON/CSV; use something like `(x * 10) rounded / 10.0` (or print with printShowingDecimalPlaces: 1 for CSV) and test the printed form.
- Symbols must be converted to Strings in asDictionary (STONJSON may otherwise write them oddly); keys of the dictionaries should be Strings too.
- `MtMeteorScope` is a new class in MeteorScope-Core with only an instVar `scorer` and no methods; its methods are Tonel extension files (`MtMeteorScope.extension.st`) in MeteorScope-Scorer (class side packageNameMatches: / packages: / collector:, instance side scorer) and MeteorScope-Reporter (reporter, reportJson, reportJsonTo:, reportCsv, reportCsvTo:). Extension methods in Tonel use the category `*MeteorScope-Scorer` / `*MeteorScope-Reporter` form.
- BaselineOfMeteorScope (src/BaselineOfMeteorScope/BaselineOfMeteorScope.class.st): add package MeteorScope-Reporter (requires MeteorScope-Scorer), make MeteorScope-Tests also require it, add MeteorScope-Tests-ReporterFixture (requires MeteorScope-Tests) to the Tests group, add a `Reporter` group, and make `default` = Core + Scorer + Reporter. Also update CLAUDE.md (import order list, Architecture, Conventions about fixture packages and groups) and README (Package structure, Loading/groups, usage example).
- Import order becomes: BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Reporter, MeteorScope-Tests, MeteorScope-Tests-PackageFixture, MeteorScope-Tests-ReporterFixture (all with absolute paths under /home/mumez/git/MeteorScope.ab-1796308486532/src).
- Do not modify MeteorScope-Tests-PackageFixture (the spec says so); changing it would also change expectations in MtPackageMetricsTest, MtMetricsCollectorTest and MtMeteorScorerTest.
- `reportJsonTo:` / `reportCsvTo:` tests should write into a temporary location (e.g. FileSystem memory, or a file under FileLocator imageDirectory / a temp dir that the test deletes) and never outside it.
- Fixture classes in MeteorScope-Tests-ReporterFixture need known, distinct scores (including some >= 10, some between 0 and 10, some 0, ties to test ordering by class name, and at least one excluded class such as a trait) so ordering, minScore, worst:, topPercent:, summary percentiles and excluded[] can be asserted. Use the thresholds in MtMeteorScorer class>>#defaultRules to design them.
'.
script := AgenticBrowser scriptBy: [ :builder |
    builder sharedDirectoryPath: '/home/mumez/git/MeteorScope.ab-1796308486532'.
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Design Meteor score reporter'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796308486532, linked worktree, branch ab-1796308486532). Read CLAUDE.md first. Do not commit, push, or switch branches; leave every change uncommitted. Do not change the kanban issue. Phase: DESIGN only. Design the Meteor score reporter feature (kanban issue 1796308486532) described below: MeteorScope-Reporter package with MtMeteorScoreReporter, the MtMeteorScope facade (class in Core, extension methods in Scorer and Reporter), filters (minScore:, worst:/worst, topPercent:), ordering and rank, summary (classCount, zeroScoreRatio, p50/p90/p95/p99 matching simulate.py, max, minScoreCount, excludedCount, excludedByReason), asDictionary / JSON / CSV shapes, file output, Baseline changes, the MeteorScope-Tests-ReporterFixture classes with their expected scores (computed from MtMeteorScorer class>>#defaultRules and the scorer code), and a test plan for MtMeteorScoreReporterTest and MtMeteorScopeTest. Read the relevant code (src/MeteorScope-Scorer, src/MeteorScope-Core/MtMetricsCollector.class.st, src/BaselineOfMeteorScope, README.md) and simulate.py; read-only image lookups via MCP are allowed, but do not edit, import, or create code. Write the design to /home/mumez/git/MeteorScope.ab-1796308486532/docs/scripting-features/feature-meteor-score-reporter.design.md (create the parent directory if needed). End your reply with that path. The agreed spec, background and codebase notes follow verbatim (the spec wins over anything else you read; within it, the section 詳細仕様 (2026-12-11 合意) wins over earlier sections):

' , spec ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Implement Meteor score reporter (TDD)'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796308486532, linked worktree, branch ab-1796308486532). Read CLAUDE.md first. Do not commit, push, or switch branches; leave every change uncommitted. Do not change the kanban issue. Phase: IMPLEMENT with TDD. First read the design document /home/mumez/git/MeteorScope.ab-1796308486532/docs/scripting-features/feature-meteor-score-reporter.design.md (also given in the previous topic result). Write failing tests in MeteorScope-Tests (MtMeteorScoreReporterTest, MtMeteorScopeTest) and the fixture package MeteorScope-Tests-ReporterFixture, import them and confirm they fail; then implement (MeteorScope-Reporter, MtMeteorScope in Core, its extensions in Scorer and Reporter, BaselineOfMeteorScope), re-import and run run_package_test for MeteorScope-Tests until everything is green. Import order (smalltalk-interop MCP import_package, absolute paths under /home/mumez/git/MeteorScope.ab-1796308486532/src): BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Reporter, MeteorScope-Tests, MeteorScope-Tests-PackageFixture, MeteorScope-Tests-ReporterFixture (skip packages that do not exist yet). Every new class needs a CRC class comment. Update README.md (usage example, package structure, groups) and CLAUDE.md (import order, Architecture, Conventions). If you change code directly in the image, export it back to Tonel. Report the files changed and the final test counts. The agreed spec, background and codebase notes follow verbatim (the spec wins over anything else you read; within it, the section 詳細仕様 (2026-12-11 合意) wins over earlier sections):

' , spec.
            t goal: 'all tests in MeteorScope-Tests, including the new MtMeteorScoreReporterTest and MtMeteorScopeTest, pass in the image and the Tonel files under src match the image' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Review Meteor score reporter'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796308486532, linked worktree, branch ab-1796308486532). Read CLAUDE.md first. Do not commit, push, or switch branches; leave every change uncommitted. Do not change the kanban issue. Phase: REVIEW only. Use a code review skill to comprehensively review all uncommitted changes implementing the Meteor score reporter: run git diff for modified files and git status --short to list untracked files, then read each untracked file in full. Check them against the spec below and the design document /home/mumez/git/MeteorScope.ab-1796308486532/docs/scripting-features/feature-meteor-score-reporter.design.md (report deviations), and against CLAUDE.md conventions (method categories, CRC class comments, README/CLAUDE.md in sync, Baseline groups, both class and instance side where relevant). Check correctness in particular: filter semantics (minScore always applied, AND-combined, each message answers a copy, 0-score classes never listed), ordering and rank, percentile formula matching simulate.py, summary computed over all non-excluded classes regardless of filters, minScoreCount, excluded handling, JSON/CSV shapes and rounding, RFC 4180 quoting, UTF-8 overwrite file output for String and FileReference, and that MeteorScope-Tests-PackageFixture and defaultRules were not changed. Report concrete findings with file and line; do not fix anything. The agreed spec, background and codebase notes follow verbatim (the spec wins over anything else you read; within it, the section 詳細仕様 (2026-12-11 合意) wins over earlier sections):

' , spec ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Fix review findings'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796308486532, linked worktree, branch ab-1796308486532). Read CLAUDE.md first. Do not commit, push, or switch branches; leave every change uncommitted. Do not change the kanban issue. Phase: FIX. Address each review finding in the previous topic result. Skip any finding that is wrong, with a one-line reason. After editing Tonel files, re-import the changed packages. Import order (smalltalk-interop MCP import_package, absolute paths under /home/mumez/git/MeteorScope.ab-1796308486532/src): BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Reporter, MeteorScope-Tests, MeteorScope-Tests-PackageFixture, MeteorScope-Tests-ReporterFixture (skip packages that do not exist yet). Re-run run_package_test for MeteorScope-Tests. Report what you fixed, what you skipped and why, and the test counts. The agreed spec, background and codebase notes follow verbatim (the spec wins over anything else you read; within it, the section 詳細仕様 (2026-12-11 合意) wins over earlier sections):

' , spec ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Lint and finish'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796308486532, branch ab-1796308486532). Do not commit, push, or switch branches; leave every change uncommitted. Phase: LINT AND FINISH. Use the st-lint skill (or the smalltalk-validator MCP tools) on every Tonel file changed or added by the uncommitted work (see git status --short), and check them against the style guide in the smalltalk-developer skill. Fix what they find, keeping CRC class comments complete. Then re-import all packages. Import order (smalltalk-interop MCP import_package, absolute paths under /home/mumez/git/MeteorScope.ab-1796308486532/src): BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Reporter, MeteorScope-Tests, MeteorScope-Tests-PackageFixture, MeteorScope-Tests-ReporterFixture (skip packages that do not exist yet). Run run_package_test for MeteorScope-Tests and report the lint findings fixed and the final pass, fail and error counts.' ]
    } agentBy: [ :a | a claude ] ].
script settings orchestrationStepWaitTimeoutSeconds: 1800.
(script steps at: 2) waitTimeoutSeconds: 3600.
script forkRunThen: [ :orc | Transcript crShow: 'Done: ' , orc result ]
    onTimeout: [ :timeoutStep :ex | Transcript crShow: 'Timed out: ' , timeoutStep printString ].
script register
````

## How to run

Paste the script above into a Pharo Playground, or ask the assistant to run it via st-eval. `forkRunThen:onTimeout:` runs the orchestration in the background and returns immediately — watch for the completion block's own report (e.g. via Transcript), the `onTimeout:` block's report if a step stalls, or check progress with `AbOrchestrationManager default orchestrationAt:` and the id returned by `register` (the value of the script's last expression: in a Playground, select the whole script and use "Print it" to see it; via st-eval it is the returned result).
