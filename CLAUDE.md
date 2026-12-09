# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

MeteorScope is a small Pharo (12+, developed on 14.0) library of code metrics for classes and methods. Sources are Tonel files under `src/` (`.project` sets `srcDirectory: src`). There is no build/CLI toolchain: all compiling and testing happens inside a running Pharo image, reached through the `smalltalk-interop` MCP server.

## Development workflow

Edit `.st` files → import into the image → run tests.

- **Import** (always with absolute paths to `src/`, in dependency order): `BaselineOfMeteorScope`, `MeteorScope-Core`, `MeteorScope-Scorer`, `MeteorScope-Tests`, then `MeteorScope-Tests-PackageFixture`. Re-import a package after editing any of its files.
- **Run all tests**: `run_package_test` with package `MeteorScope-Tests`.
- **Run one test class**: `run_class_test` with e.g. `MtMethodMetricsTest`.
- **Quick checks**: `eval`, e.g. `(MtMethodMetrics on: (OrderedCollection >> #add:)) nestingDepth`.
- If code is changed directly in the image, export it back to Tonel (`export_package`) before committing.
- `pds.json` configures pharo-dev-spaces (per-session Pharo image slots) for this repo.

## Architecture

- **Facades**: `MtPackageMetrics on: aPackage`, `MtClassMetrics on: aClass` and `MtMethodMetrics on: aCompiledMethod` are the public entry points. Simple metrics are computed inline from the package/class/method (e.g. `numArgs`, `ast temporaries`, `linesOfCode`); AST-walking metrics are delegated to analyzer classes. All subclass the abstract `MtMetrics`, whose `collectAll` performs every selector in the `metrics` category and returns an `MtMetricsResults` (`type` from the subclass's `resultsType`, plus `resultDict`). So a new public metric must go in the `metrics` category, and helpers must not.
- **Analyzers** (`Mt*Analyzer`): stateless objects with a class-side convenience selector (`depthOf:`, `countOf:`, `inheritedVariablesOf:`) that walk the method's RB AST (`aCompiledMethod ast`). New AST-based method metrics should follow this pattern: add an analyzer, then a delegating message on `MtMethodMetrics`.
- **Meteor score** (package `MeteorScope-Scorer`, depends on Core): built on `MtMetricsCollector` / `MtMetricsResults`. `MtMeteorScorer packageNameMatches:` / `packages:` / `collector:` scores every class result of the collected packages and answers one `MtMeteorClassScorer` per class result (`classScorers`, excluded ones included with `exclusionReasons`); `MtMeteorScorer classScorerOf: aClass in: aPackage` scores one class within a package via `MtMetricsCollector>>#resultsForClass:in:` (`classScorerOf:` uses the class's own package). A class scorer grades its class result and the method results among its children with `MtMeteorScoreRule`s (data: item name, unit, metric selectors read from the results with `at:`, thresholds, weight), and its `breakdown` holds immutable score entries (`MtMeteorClassScoreEntry` / `MtMeteorMethodScoreEntry`, subclasses of `MtMeteorScoreEntry`). Exclusion (traits, FFI type classes, the SharedPool exemption, literal-only / no-statement / primitive / FFI-call methods) is a scoring policy held by `MtMeteorScoreExclusion`, not by the metrics facades. For a class a package only extends (`MtMeteorClassScorer>>#isExtension`), the extension part (the class result's children, i.e. the extension methods that package adds) is scored with the method rules only, since the class result values describe the whole class; extension scoring is on by default and `MtMeteorScoreExclusion>>#excludesExtensions:` true excludes extensions as a whole as `#extension` (`exclusionReasonsOfClass:in:`). The default thresholds live in `MtMeteorScorer class>>#defaultRules`. The scorer classes are not `MtMetrics` subclasses and do not add metrics to the facades.
- Everything must also work for class-side subjects; tests cover both sides. `MtMethodMetrics` measures class-side methods like `ClassA class >> #m` as given. `MtClassMetrics on:` normalizes a metaclass to its `instanceSide` and reports class-side figures through dedicated metrics (`numberOfClassMethods`, `numberOfClassVariables`, `numberOfClassInstanceVariables`).

## Conventions

- Class prefix `Mt`. Method categories used: `instance creation`, `initialization`, `accessing`, `metrics` (metric-computing messages on the facades), `testing` (non-metric predicates such as the score exclusion rules), `constants`, `actions`, `private`, `tests`, `examples`.
- Every class carries a CRC-style class comment (Responsibility / Collaborators / Public API / Example / Internal Representation).
- Tests measure dedicated fixture classes in `MeteorScope-Tests` (`*Fixture*`) whose methods have known metric values, rather than system classes. Add or extend a fixture when adding a metric. Package metrics measure the dedicated `MeteorScope-Tests-PackageFixture` package, which defines `MtPackageMetricsFixture*` classes and extends the empty `MtPackageMetricsFixtureExtensionTarget*` classes in `MeteorScope-Tests`; adding classes or methods to it changes the expected values in `MtPackageMetricsTest`, `MtMetricsCollectorTest` and `MtMeteorScorerTest`.
- `BaselineOfMeteorScope` groups: `Core`, `Scorer`, `Tests`, `all`, `default` (= Core + Scorer). Register new packages there.
- Keep `README.md`'s Metrics section in sync when adding or changing a public metric.
