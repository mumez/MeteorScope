# Feature: MtMetricsCollector (collect all metrics for matching packages)

## Goal

`MtMetricsCollector packageNameMatches: 'MeteorScope-*'` collects every metric for each matching package, each class in it, and each method the package owns. The results form a tree that later aggregation code can walk easily. Done means the new tests and all of `MeteorScope-Tests` pass, and the README documents the collector.

Agreed spec (Kanban-lo issue 1796102048746):

- `MtMetricsCollector class >> packageNameMatches: aPattern` matches package names with a wildcard, `match:`-style and case-insensitive. It returns an `MtMetricsCollector` instance.
- The collector exposes `packageResults`, plus the flat lists `allClassResults` and `allMethodResults`.
- `MtMetricsResults` gains `subject` (the measured Package, Class or CompiledMethod) and `children`. Package results hold class results, and class results hold method results.
- Classes under a package are its `definedOrExtendedClasses`. For an extended class, the class metrics describe the whole class, but only the methods the package owns (extension methods) become its children. Instance-side and class-side methods both go under the instance-side class. This is documented in the class comment.
- Out of scope: the "meteor score" itself, statistics or aggregation, and export formats. The structure must still let a later per-class score reach a class's method results directly (see CLAUDE.local.md).
- Existing code: `MtMetrics >> collectAll`, `MtMetricsResults` (`type`, `resultDict`), and the facades `MtPackageMetrics`, `MtClassMetrics` and `MtMethodMetrics`. The fixture package `MeteorScope-Tests-PackageFixture` already exists for package-level tests.

The branch `feature/mt-metrics-collector` is checked out from `develop`. The agents leave all changes uncommitted.

## Orchestration Shape

sequential: design → implement (TDD) → review → fix → lint & finish, all via claude

## Working Directory

/home/mumez/git/MeteorScope

Design document: /home/mumez/git/MeteorScope/docs/scripting-features/feature-mt-metrics-collector.design.md (inside the working directory)

## Script

```Smalltalk
| script |
script := AgenticBrowser scriptBy: [ :builder |
    builder sharedDirectoryPath: '/home/mumez/git/MeteorScope'.
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Design MtMetricsCollector'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/mt-metrics-collector). Read CLAUDE.md and CLAUDE.local.md first, then the classes in src/MeteorScope-Core and the existing tests in src/MeteorScope-Tests and src/MeteorScope-Tests-PackageFixture.

Design (do NOT implement, do NOT edit or import code; read-only inspection of files and of the running image via the smalltalk-interop MCP tools is allowed) a new class MtMetricsCollector in MeteorScope-Core with this agreed spec:
- MtMetricsCollector class >> packageNameMatches: aPattern  finds all packages whose name matches a wildcard pattern (match:-style, case-insensitive, e.g. ''MeteorScope-*'') and answers an MtMetricsCollector instance holding the collected results.
- For every matching package, collect all metrics with the existing MtMetrics >> collectAll for: the package (MtPackageMetrics), every class in its definedOrExtendedClasses (MtClassMetrics), and every method the package owns, instance side and class side, extension methods included (MtMethodMetrics).
- Extend MtMetricsResults with subject (the measured Package, Class or CompiledMethod) and children, forming a tree: package results -> class results -> method results. Methods of both sides go under the instance-side class results.
- For a class the package only extends, the class results describe the whole class, but only the methods the package owns become its children. Document this in the class comments.
- The collector answers packageResults, plus flat enumerators allClassResults and allMethodResults, for later aggregation. A later feature will compute a per-class deduction score ("meteor score") from a class result and its method results, so a class result must reach its method results directly. The score itself is out of scope.
- Decide how a results object is filled (who sets subject and adds children: MtMetrics >> collectAll, the collector, or both), keeping MtMetrics >> collectAll backward compatible with the existing tests.

Write the design (classes, messages with their categories, responsibilities, CRC class comment outline, the handling of extended classes and class-side methods, README changes, and a concrete test plan with expected values measured against the MeteorScope-Tests-PackageFixture package and its MtPackageMetricsFixture* / MtPackageMetricsFixtureExtensionTarget* classes) to /home/mumez/git/MeteorScope/docs/scripting-features/feature-mt-metrics-collector.design.md (create the parent directory if needed). Do not commit. End your answer with the absolute path of the design document.' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Implement MtMetricsCollector (TDD)'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/mt-metrics-collector). Read CLAUDE.md, then the design document /home/mumez/git/MeteorScope/docs/scripting-features/feature-mt-metrics-collector.design.md, and implement it with TDD:
1. Write the failing tests from the design test plan in src/MeteorScope-Tests (extend fixtures only if the design says so).
2. Import the packages with absolute paths via the smalltalk-interop MCP import_package tool, in this order: /home/mumez/git/MeteorScope/src for MeteorScope-Core, MeteorScope-Tests, then MeteorScope-Tests-PackageFixture. Confirm the new tests fail.
3. Implement MtMetricsCollector and the MtMetricsResults changes in src/MeteorScope-Core as Tonel files, following CLAUDE.md conventions (Mt prefix, method categories, CRC class comments; public metrics stay in the metrics category, helpers must not go there).
4. Re-import and run run_package_test for MeteorScope-Tests until everything is green, including the existing tests.
5. Update README.md to document MtMetricsCollector and the results tree.
If you change code directly in the image, export it back to Tonel. Do not commit, do not switch branches; leave all changes uncommitted. Report the files changed and the final test counts.'.
            t goal: 'all tests in MeteorScope-Tests, including the new MtMetricsCollector tests, pass in the image and the Tonel files under src match the image' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Review MtMetricsCollector'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/mt-metrics-collector). Use a code review skill to comprehensively review all uncommitted changes that implement MtMetricsCollector. Run git diff for modified files, and git status --short to list untracked files, then read each untracked file in full (git diff alone omits new classes). Check the changes against CLAUDE.md conventions and against the design document /home/mumez/git/MeteorScope/docs/scripting-features/feature-mt-metrics-collector.design.md, and report any deviation from the design. Look for correctness bugs (class-side methods, extension methods, extended classes, packages with no classes, pattern matching), missing tests, and README accuracy. Only report concrete findings with file and line; do not fix anything.' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Fix review findings'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/mt-metrics-collector). Address each review finding in the previous topic result about the MtMetricsCollector changes. Skip any finding that is wrong, with a one-line reason. After editing Tonel files, re-import the changed packages with absolute paths (order: MeteorScope-Core, MeteorScope-Tests, MeteorScope-Tests-PackageFixture under /home/mumez/git/MeteorScope/src) via the smalltalk-interop MCP tools, and re-run run_package_test for MeteorScope-Tests. Do not commit; leave all changes uncommitted. Report what you fixed, what you skipped and why, and the test counts.' ]
    } agentBy: [ :a | a claude ].
    builder seq: {
        builder topicBy: [ :t |
            t title: 'Lint and finish'.
            t prompt: 'You are working in the Pharo project MeteorScope (/home/mumez/git/MeteorScope, branch feature/mt-metrics-collector). Use the st-lint skill (or the smalltalk-validator MCP tools) on every Tonel file changed or added by the uncommitted MtMetricsCollector work (see git status --short), and check them against the style guide in the smalltalk-developer skill. Fix what they find, keeping CRC class comments complete. Then re-import MeteorScope-Core, MeteorScope-Tests and MeteorScope-Tests-PackageFixture with absolute paths under /home/mumez/git/MeteorScope/src, run run_package_test for MeteorScope-Tests, and report the lint findings fixed and the final pass, fail and error counts. Do not commit; leave all changes uncommitted.' ]
    } agentBy: [ :a | a claude ] ].
script forkRunThen: [ :orc | Transcript crShow: 'Done: ' , orc result ]
    onTimeout: [ :timeoutStep :ex | Transcript crShow: 'Timed out: ' , timeoutStep printString ].
script register
```

## How to run

Paste the script above into a Pharo Playground, or ask the assistant to run it via st-eval. `forkRunThen:onTimeout:` runs the orchestration in the background and returns immediately. Watch for the completion block's report (e.g. via Transcript), or the `onTimeout:` block's report if a step stalls. You can also check progress with `AbOrchestrationManager default orchestrationAt:` and the id returned by `register`. That id is the value of the script's last expression: in a Playground, select the whole script and use "Print it" to see it; via st-eval it is the returned result.
