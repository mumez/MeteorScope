# Feature: Score the extension part of classes a package extends

## Goal

The Meteor score also grades the methods a package adds to classes it only extends (kanban issue 1796562198654):

- The extension part is scored per (package, extended class), using the class result `MtMetricsCollector` already builds for an extended class (its children are the extension methods that package added). Extension scorers (`MtMeteorClassScorer>>#isExtension`) apply only method rules. Class rules are not applied, because the class result values describe the whole class, not the extension. Extension scoring is on by default.
- `MtMetricsCollector` and the Core facades do not change. No new public metrics: the number of extended classes is the existing `MtPackageMetrics>>#numberOfExtendedClasses` (not used for deductions), and the number of extension methods per extended class is the extended class result's `children size` (documented).
- `MtMeteorScoreExclusion` gets `excludesExtensions` / `excludesExtensions:` (default false) and `exclusionReasonsOfClass:in:` (keeps `exclusionReasonsOfClass:`). With `excludesExtensions` true, an extension scorer is excluded as a whole with `#extension`, as before. An extension of a Trait / FFI type class is excluded with `#trait` / `#ffiType`. Method exclusion rules apply to extension methods too.
- `MtMeteorScorer class>>#classScorerOf:in:` is added; `classScorerOf:` delegates to it with the class's own package.
- `MeteorScope-Tests-PackageFixture` gets one extension method that triggers a method rule (4 arguments); expectations in `MtPackageMetricsTest`, `MtMetricsCollectorTest`, `MtMeteorScorerTest` (and any other affected test) are updated. All of `MeteorScope-Tests` is green.
- Class comments of `MtMeteorScorer`, `MtMeteorClassScorer`, `MtMeteorScoreExclusion`, CLAUDE.md Architecture and README updated (README Metrics section unchanged).
- Out of scope: package-level score, extension-specific class rules/thresholds, survey re-run.
- Generated unattended from the agreed spec on the kanban issue; no further clarification was asked.

## Orchestration Shape

sequential: implement (TDD) → review → fix → lint & finish, all via claude

## Working Directory

/home/mumez/git/MeteorScope.ab-1796562198654 (linked worktree, branch ab-1796562198654, PR base develop)

## Script

```Smalltalk
| script |
script := AgenticBrowser scriptBy: [ :builder |
    builder sharedDirectoryPath: '/home/mumez/git/MeteorScope.ab-1796562198654'.
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Implement extension scoring (TDD)'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796562198654, branch ab-1796562198654). Read CLAUDE.md first, then src/MeteorScope-Scorer/MtMeteorScorer.class.st, MtMeteorClassScorer.class.st, MtMeteorScoreExclusion.class.st, src/MeteorScope-Core/MtMetricsCollector.class.st (resultsForClass:in:, extended classes), src/MeteorScope-Tests-PackageFixture and the scorer tests in src/MeteorScope-Tests.

Agreed spec (kanban issue 1796562198654): the Meteor score must also grade the extension part of classes a package only extends.
1. Score the extension part per (package, extended class), using the class result MtMetricsCollector already builds for an extended class (its children are the extension methods the package added). An extension scorer (MtMeteorClassScorer>>isExtension, already exists) applies ONLY method rules; class rules are not applied, because the class result values describe the whole class, not the extension part. Extension scoring is enabled by default. Today MtMeteorClassScorer>>exclusionReasons appends #extension unconditionally when isExtension, and breakdown applies class rules via classEntryFor:; change that.
2. Do not change MtMetricsCollector or the Core facades (MeteorScope-Core). Scorer-only change. Add no new public metrics. The number of extended classes is the existing MtPackageMetrics>>numberOfExtendedClasses (not used for deductions); the number of extension methods per extended class is the extended class result children size (document this in the class comments).
3. MtMeteorScoreExclusion: add excludesExtensions / excludesExtensions: (default false) and exclusionReasonsOfClass: aClass in: aPackage (keep the existing exclusionReasonsOfClass:). When excludesExtensions is true, an extension is excluded as a whole with #extension, as today. An extension of a Trait or an FFI type class is excluded as a whole with #trait / #ffiType, as today. Method exclusion rules (literal-only, no statements, primitive, FFI call) apply to extension methods too. Methods other packages add to a class are not scored with that class (the collector children already guarantee this). Predicates go in the testing category; helpers in private, never in metrics.
4. Add MtMeteorScorer class >> classScorerOf: aClass in: aPackage (metaclass replaced by its instance side); classScorerOf: delegates to it with the class own package.

TDD:
a. Add one extension method to src/MeteorScope-Tests-PackageFixture (e.g. on MtPackageMetricsFixtureExtensionTargetA, an instance-side method with 4 arguments so it triggers the argument-count method rule; check MtMeteorScorer class>>defaultRules for the threshold). Write failing tests: extension scored by default (breakdown has the method rule entry, score > 0, not excluded); excluded with #extension when excludesExtensions is true; Trait / FFI type extension targets excluded with #trait / #ffiType (e.g. build an MtMeteorClassScorer on a class result of a trait or FFI type fixture with a package that is not its own); class rules are not applied to an extension scorer; classScorerOf:in: and exclusionReasonsOfClass:in:. Update expectations in MtPackageMetricsTest, MtMetricsCollectorTest, MtMeteorScorerTest and any other test affected by the new fixture method.
b. Import with absolute paths via the smalltalk-interop MCP import_package tool, from /home/mumez/git/MeteorScope.ab-1796562198654/src, in this order: BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Tests, MeteorScope-Tests-PackageFixture. Confirm the new tests fail.
c. Implement in MeteorScope-Scorer, re-import, run run_package_test for MeteorScope-Tests, and iterate until everything is green.
d. Update the CRC class comments of MtMeteorScorer, MtMeteorClassScorer and MtMeteorScoreExclusion, the Architecture section of CLAUDE.md and the relevant README.md parts (the README Metrics section does not change).

Out of scope: package-level score, extension-specific class rules or thresholds, survey re-run, docs/internal-memo. If you change code directly in the image, export it back to Tonel. Do not commit, do not switch branches; leave all changes uncommitted. Report the files changed and the final test counts.'.
            t goal: 'all tests in MeteorScope-Tests, including the new extension scoring tests, pass in the image and the Tonel files under src match the image' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Review extension scoring'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796562198654, branch ab-1796562198654). Use a code review skill to comprehensively review all uncommitted changes that make the Meteor score grade the extension part of classes a package only extends (method rules only, no class rules; on by default; MtMeteorScoreExclusion excludesExtensions / excludesExtensions: and exclusionReasonsOfClass:in:; MtMeteorScorer class>>classScorerOf:in:). Run git diff for modified files, and git status --short to list untracked files, then read each untracked file in full. Check against CLAUDE.md conventions (helpers not in the metrics category, CRC class comments, README and CLAUDE.md in sync, both instance and class side covered). Check correctness: class rules never applied to extension scorers, #extension only when excludesExtensions is true, Trait / FFI type extension targets still excluded, method exclusion rules applied to extension methods, classScorerOf: delegating to classScorerOf:in:, metaclass handling, that MeteorScope-Core (MtMetricsCollector and facades) and the thresholds in MtMeteorScorer class>>defaultRules were not changed, and that test expectations were updated consistently. Only report concrete findings with file and line; do not fix anything.' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Fix review findings'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796562198654, branch ab-1796562198654). Address each review finding in the previous topic result about the extension scoring changes. Skip any finding that is wrong, with a one-line reason. After editing Tonel files, re-import the changed packages with absolute paths under /home/mumez/git/MeteorScope.ab-1796562198654/src (order: BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Tests, MeteorScope-Tests-PackageFixture) via the smalltalk-interop MCP tools, and re-run run_package_test for MeteorScope-Tests. Do not commit; leave all changes uncommitted. Report what you fixed, what you skipped and why, and the test counts.' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Lint and finish'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope.ab-1796562198654, branch ab-1796562198654). Use the st-lint skill (or the smalltalk-validator MCP tools) on every Tonel file changed or added by the uncommitted work (see git status --short), and check them against the style guide in the smalltalk-developer skill. Fix what they find, keeping CRC class comments complete. Then re-import BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Tests and MeteorScope-Tests-PackageFixture with absolute paths under /home/mumez/git/MeteorScope.ab-1796562198654/src, run run_package_test for MeteorScope-Tests, and report the lint findings fixed and the final pass, fail and error counts. Do not commit; leave all changes uncommitted.' ]
    } agentBy: [ :a | a claude ] ].
script forkRunThen: [ :orc | Transcript crShow: 'Done: ' , orc result ]
    onTimeout: [ :timeoutStep :ex | Transcript crShow: 'Timed out: ' , timeoutStep printString ].
script register
```

## How to run

Paste the script above into a Pharo Playground, or ask the assistant to run it via st-eval. `forkRunThen:onTimeout:` runs the orchestration in the background and returns immediately — watch for the completion block's own report (e.g. via Transcript), the `onTimeout:` block's report if a step stalls, or check progress with `AbOrchestrationManager default orchestrationAt:` and the id returned by `register` (the value of the script's last expression: in a Playground, select the whole script and use "Print it" to see it; via st-eval it is the returned result).
