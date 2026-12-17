# Feature: MtMeteorScoreExclusionにTest関連クラスの排除ルールを追加

## Goal

`MtMeteorScoreExclusion` excludes test-related classes (subclasses of TestCase / TestSuite / TestResource, classes of packages matching `*-Tests*` `*-Test` `*Test-*` `*Tests`, and extensions made by such packages) with `#testRelated`, controlled by `shouldExcludeTestRelatedClasses` (default true). `excludesExtensions` / `excludesExtensions:` are renamed to `shouldExcludeExtensions` / `shouldExcludeExtensions:` (old selectors removed), with `MtMeteorScorer` forwarders, tests, class comments, README, docs/meteor-score.md and CLAUDE.md updated. All of `MeteorScope-Tests` is green (kanban issue 1797425498743-mtmeteorscoreexclusionにtestクラスの排除ルールを追加).

Generated unattended from the agreed spec on the kanban issue; the spec is passed verbatim to the implement, review and fix phases. No further clarification was asked.

## Orchestration Shape

sequential: implement (TDD) → review → fix → lint & finish, all via claude

## Working Directory

/home/mumez/git/MeteorScope.ab-1797425498743 (linked worktree, branch ab-1797425498743, PR base develop)

## Script

```Smalltalk
| spec script |
spec := '=== Issue ===
Kanban-lo issue id: 1797425498743-mtmeteorscoreexclusionにtestクラスの排除ルールを追加
You may read the whole issue with the kanban-lo skill (fetch-issue) if you need more detail, but you must NOT change the issue in any way. The spec below wins over anything else you read there.

=== Background (from the issue; the spec below wins where they conflict) ===
MtMeteorScoreExclusionにテスト関連クラスの排除ルールを追加。デフォルトはtrue(排除)。テスト用クラスは書き方が特殊(共通化よりもフラットに書く、fixture用途でデータメソッドが増えるなど)になり、ノイズとなることが多いため。

(excludesExtensions: も shouldExcludeExtensions: にリネーム。現状のメソッド名は Booleanを受け取ることがわかりにくい)
b. shouldExcludeTestRelatedClasses: -> a に加えて、`*Test[s?]*`にマッチするカテゴリのクラスを一律排除。Fixture用のクラスも対象にできるので、実装の難易度は上がるがbのほうが望ましい。

## 懸念点

誤検知で排除されるクラスが出てくる -> 将来強制的に対象に加える `alwasyIncludeClasses: {排除しないクラス群} ` などの設定があっても良いかも。現時点では誤検知は許容する (Testsカテゴリでテスト以外のクラスが入ることはほぼなさそう)

=== Spec (agreed; authoritative) ===
## 明確化された仕様 (2026-12-16)

### 振る舞い
- `MtMeteorScoreExclusion` にテスト関連クラスの除外ルールを追加する。設定は `shouldExcludeTestRelatedClasses` / `shouldExcludeTestRelatedClasses: aBoolean` で、デフォルトは **true**(除外する)
- テスト関連の判定 `isTestRelated: aClass in: aPackage`(metaclass は instanceSide に置き換える)は、次のいずれかに当てはまれば true
  1. クラスが TestCase / TestSuite / TestResource のサブクラスである(ルート自身は対象外。SUnit が無いイメージでも動くように、FFI ルートと同じく名前で引く)
  2. クラス自身のパッケージ名がパターン `''*-Tests*'' ''*-Test'' ''*Test-*'' ''*Tests''` のどれかに一致する(大文字小文字を区別する。調査の collect.st と同じパターン。パッケージタグは見ない)
  3. 集計しているパッケージ(aPackage)の名前が同じパターンに一致する(テストパッケージが非テストクラスに追加した拡張部分も除外する)
- `exclusionReasonsOfClass: aClass in: aPackage`: 設定が true で、かつテスト関連なら `#testRelated` を追加する。理由の順序は `#trait` / `#ffiType`(従来どおり)、`#testRelated`、`#extension`
- 設定が false の場合は従来どおりの結果になる
- `exclusionReasonsOfClass:`(パッケージ無し版)は変更しない
- 誤検知(パターンに一致する非テストクラス)は現時点では許容する

### 変更対象
- `MtMeteorScoreExclusion`: instVar `shouldExcludeTestRelatedClasses`(initialize で true)。`shouldExcludeTestRelatedClasses` / `shouldExcludeTestRelatedClasses:` / `isTestRelated:in:` を追加する。テストのルートクラス名とパッケージ名パターンは `constants` カテゴリに置く。`exclusionReasonsOfClass:in:` を拡張する。クラスコメントを更新する
- リネーム: `excludesExtensions` / `excludesExtensions:` を `shouldExcludeExtensions` / `shouldExcludeExtensions:` に変える(instVar も変える)。旧セレクタは**削除**する(deprecated エイリアスは残さない)
- `MtMeteorScorer`: `excludesExtensions:` の転送を `shouldExcludeExtensions:` にリネームし、`shouldExcludeTestRelatedClasses:` の転送を追加する。クラスコメントを更新する
- `MtMeteorScope` のクラスコメントの例と、旧セレクタを使っているテストを更新する
- 自プロジェクトのテスト: fixture パッケージ(MeteorScope-Tests-ReporterFixture / -PackageFixture)はパターンに一致するため、fixture パッケージを採点するテスト(MtMeteorScorerTest, MtMeteorClassScorerTest, MtMeteorScoreReporterTest, MtMeteorScopeTest など)では `shouldExcludeTestRelatedClasses: false` を設定する。fixture パッケージ名と期待値は変更しない
- ドキュメント: README.md(Detailed usage / Configuration の表)、docs/meteor-score.md(除外ルール、設定例)、CLAUDE.md(Architecture の除外の記述、`excludesExtensions:` の記述)

### 完了条件
- MtMeteorScoreExclusionTest に次のテストがあり、通る
  - デフォルトが true であること
  - TestCase のサブクラスが `#testRelated` になること(クラス側の指定も含む)
  - 名前がパターンに一致するパッケージのクラスが `#testRelated` になること
  - テストパッケージによる拡張部分が `#testRelated` になること
  - 設定が false なら除外されないこと
  - 理由の順序(`#testRelated` と `#extension` の両方が付くケース)
- リネーム後の `shouldExcludeExtensions:` で既存の拡張関連テストが通る
- `run_package_test MeteorScope-Tests` が全件通る
- 旧セレクタ `excludesExtensions` の参照が src/・README・docs(internal-memo と scripting-features の過去記録は除く)に残っていない

### スコープ外
- 強制的に採点対象に含める設定(`alwaysIncludeClasses:` など)
- パッケージ名パターンを設定可能にすること
- パッケージタグでの判定

### Q&A
- Q: workingDir は? → A: /home/mumez/git/MeteorScope
- Q: 判定方法は? → A: TestCase / TestSuite / TestResource のサブクラス、またはパッケージ名が調査のパターンに一致するもの(タグは見ない)
- Q: デフォルト true で自プロジェクトの fixture が除外される問題は? → A: テスト側で false を設定する。fixture 名は変えない
- Q: 旧セレクタ excludesExtensions: は? → A: 削除する
- Q: テストパッケージによる拡張部分は? → A: 集計しているパッケージ名でも判定して除外する
- Q: 除外理由のシンボルは? → A: `#testRelated`

=== Codebase notes (verify these yourself; they are not part of the spec)
- The fixture classes used by the existing exclusion/scorer tests (MtScoreExclusionFixture*, MtPackageMetricsFixtureExtensionTarget*, MtMeteorScoreReporterFixtureExtensionTarget, ...) are defined in the package MeteorScope-Tests, whose name matches the pattern *-Tests*. With the new default (true), every existing test that calls exclusionReasonsOfClass:in: / isExcludedClass:in: or builds an MtMeteorClassScorer / MtMeteorScorer on these classes or packages (MtMeteorScoreExclusionTest, MtMeteorClassScorerTest, MtMeteorScorerTest, MtMeteorScoreReporterTest, MtMeteorScopeTest, possibly others) will start getting #testRelated. Find every affected test and set shouldExcludeTestRelatedClasses: false there, as the spec says; do not rename fixtures or change expected values.
- For the new tests that need a class/package which is NOT test related (e.g. the setting-false case is fine with fixtures, but a negative case for isTestRelated:in: needs a non-test class and package), use existing non-test classes such as a MeteorScope-Scorer / MeteorScope-Core class or a system class like OrderedCollection, rather than adding new packages (a new fixture package would change MtMetricsCollectorTest>>#testPackageNameMatchesWildcard).
- In Pharo, String>>#match: ignores case. The spec requires case-sensitive matching, so check in the image which selector matches case-sensitively (or implement it) and add a test case showing that e.g. a package named Foo-tests does not match.
- The survey script collect.st mentioned in the spec is not in this repository; the four patterns written in the spec are authoritative.
- MtMeteorScorer>>#excludesExtensions: also sends resetClassScorers; the renamed shouldExcludeExtensions: and the new shouldExcludeTestRelatedClasses: forwarders must do the same. The lists of cache-resetting setters in the MtMeteorScorer class comment, the MtMeteorScorerTest class comment and docs/meteor-score.md (the paragraph after the classScorers description) must be updated too.
- Old selector occurrences to update (outside docs/internal-memo and docs/scripting-features): src/MeteorScope-Scorer/MtMeteorScoreExclusion.class.st, src/MeteorScope-Scorer/MtMeteorScorer.class.st, src/MeteorScope-Core/MtMeteorScope.class.st (class comment), src/MeteorScope-Tests/MtMeteorScoreExclusionTest.class.st, MtMeteorScorerTest.class.st, MtMeteorClassScorerTest.class.st, MtMeteorScopeTest.class.st (comments included), README.md, docs/meteor-score.md, CLAUDE.md.
- TestCase, TestSuite and TestResource all exist in Pharo SUnit; look them up by name like #ffiTypeRootNames does for FFI.
'.
script := AgenticBrowser scriptBy: [ :builder |
    builder sharedDirectoryPath: '/home/mumez/git/MeteorScope.ab-1797425498743'.
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Implement test-related class exclusion (TDD)'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1797425498743, branch ab-1797425498743). Read CLAUDE.md first. Implement the spec below with TDD. Read src/MeteorScope-Scorer/MtMeteorScoreExclusion.class.st, src/MeteorScope-Scorer/MtMeteorScorer.class.st and the tests in src/MeteorScope-Tests that use them first.
a. Write the failing tests listed in the spec completion conditions in MtMeteorScoreExclusionTest (and rename existing uses of excludesExtensions / excludesExtensions:).
b. Import with absolute paths via the smalltalk-interop MCP import_package tool, from /home/mumez/git/MeteorScope.ab-1797425498743/src, in this order: BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Reporter, MeteorScope-Tests, MeteorScope-Tests-PackageFixture, MeteorScope-Tests-ReporterFixture. Confirm the new tests fail.
c. Implement in MeteorScope-Scorer (predicates in the testing category, settings in accessing, root names and patterns in constants, never in metrics), set shouldExcludeTestRelatedClasses: false in every test that scores the fixture packages or fixture classes, re-import, run run_package_test for MeteorScope-Tests and iterate until everything is green.
d. Update the CRC class comments (MtMeteorScoreExclusion, MtMeteorScorer, MtMeteorScope example, affected test class comments), README.md, docs/meteor-score.md and CLAUDE.md as the spec says, and make sure no excludesExtensions reference remains in src/, README.md, CLAUDE.md or docs/ (except docs/internal-memo and docs/scripting-features).
If you change code directly in the image, export it back to Tonel. Do not commit, do not switch branches; leave all changes uncommitted. Report the files changed and the final test counts.

' , spec.
            t goal: 'all tests in MeteorScope-Tests, including the new test-related exclusion tests, pass in the image and the Tonel files under src match the image' ] }
        agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Review test-related class exclusion'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1797425498743, branch ab-1797425498743). Read CLAUDE.md first. Use a code review skill to comprehensively review all uncommitted changes implementing the spec below. Run git diff for modified files, and git status --short to list untracked files, then read each untracked file in full. Judge the changes against the spec: any deviation from the spec counts as a finding. Also check CLAUDE.md conventions (method categories, CRC class comments, docs in sync, both instance and class side covered), case-sensitive pattern matching, the order of reasons (#trait / #ffiType, #testRelated, #extension), that exclusionReasonsOfClass: without a package is unchanged, that the old selectors are removed with no deprecated alias, that the scorer forwarders reset the class scorers, and that fixture package names and expected values were not changed. Only report concrete findings with file and line; do not fix anything.

' , spec ] }
        agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Fix review findings'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1797425498743, branch ab-1797425498743). Read CLAUDE.md first. Address each review finding in the previous topic result. Skip any finding that is wrong, with a one-line reason. The spec below is only for judging whether a finding is right: fix the findings, not other gaps you notice (report those instead). After editing Tonel files, re-import the changed packages with absolute paths under /home/mumez/git/MeteorScope.ab-1797425498743/src (order: BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Reporter, MeteorScope-Tests, MeteorScope-Tests-PackageFixture, MeteorScope-Tests-ReporterFixture) via the smalltalk-interop MCP tools, and re-run run_package_test for MeteorScope-Tests. Do not commit; leave all changes uncommitted. Report what you fixed, what you skipped and why, other gaps noticed, and the test counts.

' , spec ] }
        agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Lint and finish'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1797425498743, branch ab-1797425498743). Read CLAUDE.md first. Use the st-lint skill (or the smalltalk-validator MCP tools) on every Tonel file changed or added by the uncommitted work (see git status --short), and check them against the style guide in the smalltalk-developer skill. Fix what they find, keeping CRC class comments complete. Then re-import BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Reporter, MeteorScope-Tests, MeteorScope-Tests-PackageFixture, MeteorScope-Tests-ReporterFixture with absolute paths under /home/mumez/git/MeteorScope.ab-1797425498743/src, run run_package_test for MeteorScope-Tests, and report the lint findings fixed and the final pass, fail and error counts. Do not commit; leave all changes uncommitted.' ] }
        agentBy: [ :a | a claude ] ].
script forkRunThen: [ :orc | Transcript crShow: 'Done: ' , orc result ]
    onTimeout: [ :timeoutStep :ex | Transcript crShow: 'Timed out: ' , timeoutStep printString ].
script register
```

## How to run

Paste the script above into a Pharo Playground, or ask the assistant to run it via st-eval. `forkRunThen:onTimeout:` runs the orchestration in the background and returns immediately — watch for the completion block's own report (e.g. via Transcript), the `onTimeout:` block's report if a step stalls, or check progress with `AbOrchestrationManager default orchestrationAt:` and the id returned by `register` (the value of the script's last expression: in a Playground, select the whole script and use "Print it" to see it; via st-eval it is the returned result).
