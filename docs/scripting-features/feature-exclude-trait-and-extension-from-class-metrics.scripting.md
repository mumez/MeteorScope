# Feature: Exclude trait-derived and foreign-extension methods/slots from MtClassMetrics

## Goal

`MtClassMetrics` counts only what the class's own package defines (kanban issue 1796559217518):

- `numberOfMethods` / `numberOfClassMethods` count only methods with `method package == class package` and `isFromTrait not` (a method overriding a trait method counts; a class with a nil package is compared with `==` as-is, the same criterion as `MtMeteorScorer>>isTargetMethod:`).
- `numberOfVariables` / `numberOfClassInstanceVariables` exclude slots whose names are in `traitComposition slots` (subtract by name: on the class side `traitComposition slots` also lists every Class slot). `numberOfClassVariables` is unchanged.
- Six new metrics (category `metrics`): `numberOfTraitMethods`, `numberOfTraitClassMethods`, `numberOfForeignExtensionMethods`, `numberOfForeignExtensionClassMethods`, `numberOfTraitVariables`, `numberOfTraitClassInstanceVariables`. Exclusive classification (a trait method from another package counts as trait), so per side `selectors size = own + trait + foreign extension` and `instVarNames size = own + trait slots`.
- Tests use the existing fixtures (`MtInheritedVariableAnalyzerFixtureTraitUser`, `MtPackageMetricsFixtureExtensionTargetA/B`); `MeteorScope-Tests-PackageFixture` is not changed, so `MtPackageMetricsTest` is unchanged. All of `MeteorScope-Tests` is green.
- `MtClassMetrics` class comment, `MtMeteorScoreFixtureTraitUser` class comment and README Metrics section updated.
- Out of scope: thresholds, `numberOfMethodsInPackage:`, Scorer logic, survey re-run.

## Orchestration Shape

sequential: implement (TDD) → review → fix → lint & finish, all via claude

## Working Directory

/home/mumez/git/MeteorScope (branch feature/exclude-trait-and-extension-from-class-metrics, based on develop)

## Script

```Smalltalk
| script |
script := AgenticBrowser scriptBy: [ :builder |
    builder sharedDirectoryPath: '/home/mumez/git/MeteorScope'.
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Implement own-package class metrics (TDD)'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/exclude-trait-and-extension-from-class-metrics). Read CLAUDE.md first, then src/MeteorScope-Core/MtClassMetrics.class.st, src/MeteorScope-Scorer/MtMeteorScorer.class.st (isTargetMethod:) and the tests in src/MeteorScope-Tests.

Agreed spec (kanban issue 1796559217518): MtClassMetrics must count only what the class''s own package defines.
1. Redefine numberOfMethods and numberOfClassMethods: count only methods whose package == the class package and that are not isFromTrait. A method that overrides a trait method counts. A class with a nil package is compared with == as-is (same criterion as MtMeteorScorer>>isTargetMethod:).
2. Redefine numberOfVariables and numberOfClassInstanceVariables: exclude slots whose names are in the traitComposition slots of that side. Verified in the image: instVarNames on both sides includes trait slots (MtInheritedVariableAnalyzerFixtureTraitUser instVarNames = #(traitVar), its class instVarNames = #(traitClassVar)). On the class side, traitComposition slots also lists all the Class slots (superclass, methodDict, ...), so subtract by name, not by count. numberOfClassVariables stays unchanged.
3. Add six metrics in the metrics category: numberOfTraitMethods, numberOfTraitClassMethods, numberOfForeignExtensionMethods, numberOfForeignExtensionClassMethods, numberOfTraitVariables, numberOfTraitClassInstanceVariables. Classification is exclusive: a trait method from another package counts as trait, not as foreign extension. So per side, selectors size = own + trait + foreign extension, and instVarNames size = own + trait slots. Helpers must NOT be in the metrics category (MtMetrics>>collectAll performs every selector in it); use private.

TDD:
a. Write failing tests in src/MeteorScope-Tests/MtClassMetricsTest.class.st using the existing fixtures: MtInheritedVariableAnalyzerFixtureTraitUser (trait slots traitVar / traitClassVar and trait methods, including the TraitedClass class-side methods), MtPackageMetricsFixtureExtensionTargetA (one instance-side and one class-side extension from MeteorScope-Tests-PackageFixture) and MtPackageMetricsFixtureExtensionTargetB (one instance-side extension). Cover both sides and the sum invariants. Do NOT change MeteorScope-Tests-PackageFixture (MtPackageMetricsTest expectations must stay unchanged).
b. In MtMeteorScorerTest add a check that the totalMethods value for MtMeteorScoreFixtureTraitUser no longer includes the TraitedClass class-side methods, and fix the MtMeteorScoreFixtureTraitUser class comment, which says they count toward numberOfClassMethods and totalMethods.
c. Import with absolute paths via the smalltalk-interop MCP import_package tool, from /home/mumez/git/MeteorScope/src, in this order: BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Tests, MeteorScope-Tests-PackageFixture. Confirm the new tests fail.
d. Implement in src/MeteorScope-Core/MtClassMetrics.class.st, re-import, and run run_package_test for MeteorScope-Tests. Update the collectAll expectations in MtClassMetricsTest and MtMetricsCollectorTest for the new keys and changed values. Iterate until everything is green.
e. Update the MtClassMetrics CRC class comment (Responsibility, Public API, Example) and the README.md Metrics section.

Out of scope: do not change thresholds in MtMeteorScorer class>>defaultRules, do not add numberOfMethodsInPackage:, do not change Scorer logic, do not touch docs/internal-memo. If you change code directly in the image, export it back to Tonel. Do not commit, do not switch branches; leave all changes uncommitted. Report the files changed and the final test counts.'.
            t goal: 'all tests in MeteorScope-Tests, including the new MtClassMetrics tests for trait and foreign extension exclusion, pass in the image and the Tonel files under src match the image' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Review own-package class metrics'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/exclude-trait-and-extension-from-class-metrics). Use a code review skill to comprehensively review all uncommitted changes that make MtClassMetrics count only what the class own package defines (excluding trait-derived methods and slots and methods added by other packages) and add numberOfTraitMethods, numberOfTraitClassMethods, numberOfForeignExtensionMethods, numberOfForeignExtensionClassMethods, numberOfTraitVariables, numberOfTraitClassInstanceVariables. Run git diff for modified files, and git status --short to list untracked files, then read each untracked file in full. Check against CLAUDE.md conventions (helpers not in the metrics category, CRC class comments, README Metrics section in sync, both instance and class side covered). Check correctness: exclusive classification (a trait method from another package counts as trait), the sum invariants per side, class-side trait slot subtraction by name, nil package handling, methods that override trait methods, and that MeteorScope-Tests-PackageFixture and MtMeteorScorer thresholds were not changed. Only report concrete findings with file and line; do not fix anything.' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Fix review findings'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/exclude-trait-and-extension-from-class-metrics). Address each review finding in the previous topic result about the MtClassMetrics trait and foreign extension exclusion changes. Skip any finding that is wrong, with a one-line reason. After editing Tonel files, re-import the changed packages with absolute paths under /home/mumez/git/MeteorScope/src (order: BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Tests, MeteorScope-Tests-PackageFixture) via the smalltalk-interop MCP tools, and re-run run_package_test for MeteorScope-Tests. Do not commit; leave all changes uncommitted. Report what you fixed, what you skipped and why, and the test counts.' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Lint and finish'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/exclude-trait-and-extension-from-class-metrics). Use the st-lint skill (or the smalltalk-validator MCP tools) on every Tonel file changed or added by the uncommitted work (see git status --short), and check them against the style guide in the smalltalk-developer skill. Fix what they find, keeping CRC class comments complete. Then re-import BaselineOfMeteorScope, MeteorScope-Core, MeteorScope-Scorer, MeteorScope-Tests and MeteorScope-Tests-PackageFixture with absolute paths under /home/mumez/git/MeteorScope/src, run run_package_test for MeteorScope-Tests, and report the lint findings fixed and the final pass, fail and error counts. Do not commit; leave all changes uncommitted.' ]
    } agentBy: [ :a | a claude ] ].
script forkRunThen: [ :orc | Transcript crShow: 'Done: ' , orc result ]
    onTimeout: [ :timeoutStep :ex | Transcript crShow: 'Timed out: ' , timeoutStep printString ].
script register
```

## How to run

Paste the script above into a Pharo Playground, or ask the assistant to run it via st-eval. `forkRunThen:onTimeout:` runs the orchestration in the background and returns immediately — watch for the completion block's own report (e.g. via Transcript), the `onTimeout:` block's report if a step stalls, or check progress with `AbOrchestrationManager default orchestrationAt:` and the id returned by `register` (the value of the script's last expression: in a Playground, select the whole script and use "Print it" to see it; via st-eval it is the returned result).
