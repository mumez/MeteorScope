# Meteor score

The meteor score is a per-class penalty score: 0 when nothing stands out, growing with the size and complexity that make a class a good place to start refactoring (the metaphor: the higher the score, the more likely a meteor is to hit). It is a class-level total on purpose: how to split a long method or a crowded class has to be decided together with the class that defines it and the classes around it, and a class that grows too large after a split is penalized by another item of the same total.

This document is the reference for the scorer (package `MeteorScope-Scorer`), its exclusion policy, and the report (package `MeteorScope-Reporter`). The metrics it reads are described in [metrics.md](metrics.md); how the default thresholds were chosen is explained in [meteor-score-survey.md](meteor-score-survey.md). For a quick start, see the [README](../README.md).

## Scoring classes: MtMeteorScorer

The meteor score of a class: a penalty score that is 0 when nothing stands out and grows with the size and complexity that make the class a good place to start refactoring. `MtMeteorScorer` scores every class of a group of packages: it collects them with `MtMetricsCollector` (see [metrics.md](metrics.md#mtmetricscollector)) and scores each class result with an `MtMeteorClassScorer`.

```smalltalk
scorer := MtMeteorScorer packageNameMatches: 'Soil*'.   "or packages: aCollectionOfPackages, or collector: aCollector"
scorer classScorers.           "one MtMeteorClassScorer per class result, in the collector's order"
"A class appears once for its defining package and once for each package extending it,
 so to rank whole classes, skip the extension parts (or key the results by package too)"
scorer classScorers
    reject: [ :each | each isExcludedFromScore or: [ each isExtension ] ]
    thenCollect: [ :each | each subject -> each score ].
scorer shouldExcludeExtensions: true.   "leave the extension parts out as #extension (they are scored by default)"
scorer shouldExcludeTestRelatedClasses: false.   "score test-related classes too (excluded as #testRelated by default)"

meteor := MtMeteorScorer classScorerOf: PNGReadWriter.   "one class, scored within its own package"
"MtMeteorScorer classScorerOf: ClassA in: aPackage scores ClassA within aPackage; if aPackage only extends it, its extension part;
 an error is signaled if aPackage neither defines nor extends ClassA"
meteor score.                  "sum of the item points, e.g. 48"
meteor breakdown.              "{item name -> score entry} for the penalized items only"
(meteor breakdown at: #linesOfCode) worstSelector.   "#copyPixelsGray:"
(meteor breakdown at: #linesOfCode) asDictionary.
"=> a Dictionary like {#unit -> #method. #value -> 66. #riskGrade -> #high. #points -> 18.0. #weight -> 1.0.
    #worstSelector -> #copyPixelsGray:. #worstSide -> #instance. #otherMiddleOrHighRiskMethodsCount -> 20}"
meteor targetMethods.          "the methods the method items look at"
meteor isExcludedFromScore.    "true for traits, FFI type classes and (by default) test-related classes, and for extensions when the policy excludes them (score 0, empty breakdown)"
meteor exclusionReasons.       "e.g. #(#trait), #(#ffiType), #(#testRelated), #(#extension) or #()"
meteor isExtension.            "true if the package only extends the class: the extension part is scored"
meteor subject.                "the scored class"
meteor package.                "the package the class result was collected in"
meteor results.                "the class's MtMetricsResults; its children are the method results"
```

`classScorers` holds every class result of the collector, the excluded ones included, so the reason for each exclusion stays visible; a class in several packages appears once per package. The class scorers share the scorer's rules and exclusion policy. They are built on first use and rebuilt after `rules:`, `exclusion:`, `shouldExcludeExtensions:`, `shouldExcludeTestRelatedClasses:` or `ffiTypeRoots:`. Passing a metaclass to `classScorerOf:` or `classScorerOf:in:` scores its instance side.

### Extensions

For a class a package only extends, the class scorer grades the extension part, i.e. the extension methods that package adds (the children of the extended class result; their number is that children size). Only the method rules apply: the class rules are skipped, because the class result values describe the whole class, not the extension part. The method exclusion rules apply to extension methods too, and methods other packages add to a class are never scored with it. An extension of a trait or an FFI type class is excluded as a whole (`#trait` / `#ffiType`), and so is (by default) an extension a test package adds (`#testRelated`). Extension scoring is on by default; `exclusion shouldExcludeExtensions: true` excludes every extension as a whole with `#extension`. The number of extended classes is the package metric `numberOfExtendedClasses`; it is not graded.

## Items, thresholds and points

Items and thresholds (a value at or above a threshold earns that risk grade):

| Item | Unit | low | middle | high | Value |
|---|---|---|---|---|---|
| `totalMethods` | class | 25 | 40 | 90 | `numberOfMethods` + `numberOfClassMethods` |
| `numberOfVariables` | class | 5 | 8 | 12 | |
| `classSideState` | class | 3 | 6 | 10 | `numberOfClassVariables` + `numberOfClassInstanceVariables`; SharedPool subclasses are exempt |
| `depthInProject` | class | 4 | 5 | 7 | |
| `linesOfCode` | method | 20 | 25 | 50 | |
| `numberOfArguments` | method | 4 | 5 | 7 | |
| `numberOfTemporaryVariables` | method | 5 | 7 | 10 | |
| `nestingDepth` | method | 3 | 4 | 6 | |
| `numberOfIfTrueIfFalse` | method | 3 | 4 | 6 | |
| `numInheritedVariables` | method | 3 | 5 | 8 | `inheritedVariables size` |

### Points

- Risk grades are `#low`, `#middle` and `#high` (`riskGradeOf:`), worth 1, 3 and 9 points. Beyond the high threshold, each doubling of it adds 3 (`3 * floor(log2(value / high))`), e.g. 14 arguments → 12.
- A class item earns the points of the class's value.
- A method item earns the points of the worst target method (overflow included) plus 0.5 for each other target method graded middle or high risk, capped at 9. One method may be penalized by several items. Among equally bad methods, the worst is the first in `targetMethods` order (instance side first, then by selector).
- Each item's points are multiplied by its rule's weight (1.0 by default); `score` is the sum of the items.
- Target methods are the children of the class result (the methods the package owns on the class, trait-provided methods excluded; for an extended class, the extension methods the package adds), minus those the exclusion policy rejects (see [Score exclusions](#score-exclusions)).

### Rules and score entries

Each item is an `MtMeteorScoreRule` (item name, unit, value selectors, thresholds, weight). Its value selectors name metrics (the `metrics` category of `MtClassMetrics` / `MtMethodMetrics`) and are read from the class or method results; any other selector signals `KeyNotFound`. `MtMeteorScorer defaultRules` answers a fresh set; reweight or replace them with `rules` / `rules:`, e.g. `(scorer rules detect: [ :r | r name = #linesOfCode ]) weight: 2.0`. Each breakdown entry is an immutable `MtMeteorClassScoreEntry` or `MtMeteorMethodScoreEntry` (both subclasses of `MtMeteorScoreEntry`) with readers `ruleName`, `unit`, `value`, `riskGrade`, `points` and `weight`; method entries add `worstSelector`, `worstSide` and `otherMiddleOrHighRiskMethodsCount`. An entry's `asDictionary` holds only Symbols and Numbers, so it converts directly to STON or JSON.

To build rules of your own, use the factories `MtMeteorScorer classRule:selectors:thresholds:`, `classRule:selectors:thresholds:exemptsSharedPools:` and `methodRule:selectors:thresholds:`. `exemptsSharedPools` is false unless given; the default rules set it only for `classSideState`.

## Score exclusions

`MtMeteorScoreExclusion` is the exclusion policy of the meteor score: it tells which subjects the score should not penalize, so that data or VM-specific code does not skew the size metrics. Exclusion is a scoring policy, not a metric, so the metrics facades know nothing about it.

```smalltalk
exclusion := MtMeteorScoreExclusion new.
exclusion exclusionReasonsOfMethod: ClassA >> #methodA.   "the matching rules, e.g. #(#noStatements #primitive); empty if none"
exclusion isExcludedMethod: ClassA >> #methodA.   "true if any of the rules matches"
exclusion isLiteralOnly: aMethod.      "#literalOnly: every statement (ignoring ^) is a literal, literal array, or brace array of literals (nesting allowed)"
exclusion hasNoStatements: aMethod.    "#noStatements: empty or comment-only method"
exclusion isPrimitive: aMethod.        "#primitive: has a <primitive: ...> pragma, even with fallback code"
exclusion isFFICall: aMethod.          "#ffiCall: sends a selector beginning with ffiCall"

exclusion exclusionReasonsOfClass: ClassA.   "#(#trait), #(#ffiType) or #()"
exclusion exclusionReasonsOfClass: ClassA in: aPackage.   "the same, followed by #testRelated when shouldExcludeTestRelatedClasses is true (the default) and ClassA is test related within aPackage, then #extension when shouldExcludeExtensions is true and aPackage only extends ClassA"
exclusion isExcludedClass: ClassA in: aPackage.   "true if there is any such reason"
exclusion isExtension: ClassA in: aPackage.   "true if aPackage only extends ClassA"
exclusion shouldExcludeExtensions: true.   "exclude extension parts as a whole (default false: they are scored with the method rules)"
exclusion isTestRelated: ClassA in: aPackage.   "#testRelated: a test class, a class of a test package, or a class collected within a test package"
exclusion isTestClass: ClassA.         "subclass of TestCase, TestSuite or TestResource (testRootNames; the roots themselves are not)"
exclusion isTestPackageName: 'Foo-Tests'.   "true: matches one of testPackageNameRegexes as a whole, case-sensitively"
exclusion shouldExcludeTestRelatedClasses: false.   "score test-related classes (default true: excluded as #testRelated)"
exclusion isFFIType: ClassA.           "#ffiType: subclass of ExternalStructure or FFIEnumeration (see ffiTypeRoots / ffiTypeRoots:)"
exclusion isSharedPool: ClassA.        "subclass of SharedPool: only its class-side state is exempt, so it is not an exclusion reason"

scorer exclusion: exclusion.           "use it for every class scorer; scorer ffiTypeRoots: { ... } changes the roots"
```

An excluded method is left out of method-level scoring only; it still counts toward its class's `numberOfMethods` / `numberOfClassMethods`. An excluded class is left out of scoring as a whole. Two more class-level reasons depend on the package the class is collected in, and come in this order after `#trait` / `#ffiType`:

- `#testRelated` (when `shouldExcludeTestRelatedClasses` is true, the default): the class is a subclass of `TestCase`, `TestSuite` or `TestResource` (the roots themselves are not; they are looked up by name, so images without SUnit work), or the name of the class's own package or of the package it is collected in matches one of `'*-Tests*'`, `'*-Test'`, `'*Test-*'`, `'*Tests'` (`testPackageNameRegexes` holds them as the regular expressions `'.*-Tests.*'` `'.*-Test'` `'.*Test-.*'` `'.*Tests'`, matched with `matchesRegex:`, case-sensitively, so `Foo-tests` does not match; package tags are not looked at). Test code is written flat rather than factored, and fixtures add data methods, so it would be noise in the score. The extensions a test package adds to other classes are test related too. A non-test class in a package named like a test package is excluded as well; such false positives are accepted for now.
- `#extension` applies to a class the package only extends (the class belongs to another package), but only when `shouldExcludeExtensions` is true; by default the extension part is scored with the method rules (see [Extensions](#extensions)). Table-driven methods (a large literal array plus a loop) are not excluded. The method rules also work on class-side methods.

## Reports: MtMeteorScoreReporter, MtMeteorScoreReport and MtMeteorScope

`MtMeteorScoreReporter` holds the filters and turns the class scorers of an `MtMeteorScorer` into an `MtMeteorScoreReport`: the classes worth refactoring first, sorted and ranked, with a summary of the score distribution. A formatter writes the report as JSON (`MtMeteorScoreJsonFormatter`, which can also answer the plain Dictionary behind the JSON) or CSV (`MtMeteorScoreCsvFormatter`). `MtMeteorScope` is a facade for the default workflow, meant to be called with `eval` from agent skills and hooks:

```smalltalk
(MtMeteorScope packageNameMatches: 'Seaside-*') reportJson.        "default filters: minScore 10"
(MtMeteorScope packageNameMatches: 'Soil*') reportCsvTo: 'soil-meteor.csv'.

scope := MtMeteorScope packages: { aPackage }.   "or on: aMeteorScorer"
scope scorer shouldExcludeExtensions: true.       "the facade is for the defaults; configure through scope scorer"
reporter := scope reporter.                        "an MtMeteorScoreReporter on scope scorer, created once and kept"
"or: reporter := MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'Soil*')"
(reporter worst: 20) reportJson.
reporter worst reportJsonTo: '/tmp/worst.json'.   "String path or FileReference; UTF-8, overwrites"
(reporter worst: 20) reportSimpleJson.             "compact, without rules and excluded; also reportSimpleJsonTo:"
(reporter topPercent: 5) reportCsv.
report := (reporter minScore: 0) buildReport.      "a new MtMeteorScoreReport"
report classScorers.                               "every class scoring above 0, sorted"
report scoreOf: report classScorers first.         "also breakdownOf:, isExtension:, exclusionReasonsOf:"
report summary.                                    "classCount, zeroScoreRatio, p50..p99, max, minScoreCount, excluded..."
report jsonFormatter dictionary.                   "the report as OrderedDictionaries, before JSON"
report jsonFormatter beSimple dictionary.          "the same without rules and excluded"
report csvFormatter writeTo: '/tmp/all.csv'.
report jsonFormatter format.                       "the report's formatters: jsonFormatter, csvFormatter"
```

Each `buildReport` (and so each `reportJson`, `reportCsv`, ...) computes a new report, recording every class scorer once with the scorer's current rules, so a rule changed in place (`weight:`) shows in the next report. A report is a snapshot: it keeps the scores, breakdowns, exclusion reasons and copies of the rules it was built with, so every format written from one report agrees with every other: `report := reporter buildReport. report csvFormatter format. report jsonFormatter format`.

### Filters and ordering

Filters (each answers a new reporter, so they chain; the report applies them with AND whatever order they are sent in):

- `minScore: n`: list scores >= n. Always on, 10 by default; `minScore: 0` turns it off.
- `worst: n`: at most the first n classes. `worst` alone is `worst: 20`.
- `topPercent: p`: scores at or above P(100 - p) of the whole population. Ties are all kept, so the list can be longer than p%.
- A class scoring 0 is never listed, whatever the filters.

Classes are sorted by score descending, then class name, then package name; `rank` is the 1-based position. A class a package extends is listed as its extension part (`isExtension` true), so a class can appear once per package. Excluded classes (traits, FFI type classes, `#testRelated` by default, `#extension` when extensions are excluded) are not listed; they go to `excluded` with their reasons.

### Summary

The summary (`report summary`) covers every class result that is not excluded (zero scores included), whatever the filters: `classCount`, `zeroScoreRatio`, `p50`, `p90`, `p95`, `p99`, `max`, `minScoreCount` (scores >= minScore), `excludedCount` and `excludedByReason`. Percentiles follow the survey script `simulate.py`: over the n scores sorted ascending, P(p) is the element at 0-based index floor(p * n / 100), clamped to n - 1 (not the textbook nearest rank: on 1..100, P50 is 51). With no classes, the ratio, the percentiles and `max` are `nil` (`null` in JSON). The report's summary holds the raw values; the JSON rounds them.

### JSON and CSV

JSON (`reportJson` = `reporter buildReport jsonFormatter format` = `STONJSON toStringPretty:` of the formatter's `dictionary`) has the keys `target` (`packages`), `filters` (`minScore`, `worst`, `topPercent`), `rules` (`name`, `unit`, `thresholds`, `weight`), `summary`, `classes` (`rank`, `class`, `package`, `isExtension`, `score`, `breakdown`: rule name -> the entry's `asDictionary`, only the items with points > 0) and `excluded` (`class`, `package`, `reasons`). Symbols are written as strings. The simple form (`reportSimpleJson`, `reportSimpleJsonTo:`, or a formatter sent `beSimple`) leaves out `rules` and `excluded`, keeps the other keys in the same order and is written compact (no indentation or line breaks; the full form is pretty-printed); it is meant for coding agents, since the rules are usually the defaults and the summary already counts the excluded classes by reason.

CSV (`reportCsv` = `reporter buildReport csvFormatter format`) has a header line, then one line per listed class: `rank,class,package,isExtension,score` followed by the points of each of the scorer's rules in the `MtMeteorScorer defaultRules` order (rules that are not default rules come last, in the scorer's order), `0.0` when the rule did not penalize the class. Fields are comma-separated and quoted as in RFC 4180, lines end with LF, booleans are `true` / `false`.

Scores, points, percentiles and `max` are rounded to one decimal in the output; filtering and statistics use the raw scores. `reportJsonTo:` / `reportCsvTo:` (or a formatter's `writeTo:`) write UTF-8 to a temporary sibling file that then replaces an existing file, so a failed write leaves the old report in place; a directory is refused.

