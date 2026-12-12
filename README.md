# MeteorScope

A small collection of Pharo code metrics: size, structure, and style measurements for classes and methods.

## Requirements

- Pharo 12+ (developed and tested on Pharo 14.0; not yet verified on earlier 12/13 images)

## Loading

The project uses a Metacello baseline (`BaselineOfMeteorScope`) and Tonel-formatted sources under `src/`.

From a local checkout, load it with Metacello:

```smalltalk
Metacello new
	baseline: 'MeteorScope';
	repository: 'github://mumez/MeteorScope/src';
	load: 'all'.
```

Or import the packages directly into the image (e.g. via the `smalltalk-interop` MCP server's `import_package`, pointing at `src/`): `BaselineOfMeteorScope`, `MeteorScope-Core`, `MeteorScope-Scorer`, `MeteorScope-Reporter`, `MeteorScope-Tests`, `MeteorScope-Tests-PackageFixture`, then `MeteorScope-Tests-ReporterFixture`.

## Package structure

| Package | Role |
|---|---|
| `BaselineOfMeteorScope` | Metacello baseline; defines the `Core`, `Scorer`, `Reporter`, `Tests`, `all`, and `default` (= `Core` + `Scorer` + `Reporter`) groups |
| `MeteorScope-Core` | The metrics implementation, plus the `MtMeteorScope` facade class (its methods are extensions from `MeteorScope-Scorer` and `MeteorScope-Reporter`) |
| `MeteorScope-Scorer` | The meteor score (`MtMeteorScorer`, `MtMeteorClassScorer`, the exclusion policy, the rules and score entries), built on `MtMetricsCollector` |
| `MeteorScope-Reporter` | The meteor score report (`MtMeteorScoreReporter`: ordering, filters, summary, JSON / CSV) and the report methods of `MtMeteorScope` |
| `MeteorScope-Tests` | SUnit tests and fixtures |
| `MeteorScope-Tests-PackageFixture` | Fixture package measured by `MtPackageMetricsTest` and `MtMetricsCollectorTest` |
| `MeteorScope-Tests-ReporterFixture` | Fixture package scored by `MtMeteorScoreReporterTest` and `MtMeteorScopeTest` |

## Metrics

### MtClassMetrics

Size and inheritance metrics for a single class, covering both its instance side and its class side.

```smalltalk
metrics := MtClassMetrics on: OrderedCollection.
metrics numberOfMethods.     "methods defined directly on the class by its own package, trait methods not included"
metrics numberOfVariables.   "instance variables declared directly on the class, trait slots not included"
metrics inheritanceDepth.    "number of superclasses above the class"
metrics depthInProject.      "number of superclasses above the class within its own project"
metrics numberOfClassMethods.            "class methods defined directly on the class by its own package, trait methods not included"
metrics numberOfClassVariables.          "class variables declared directly on the class"
metrics numberOfClassInstanceVariables.  "class instance variables declared directly on the class, trait slots not included"
metrics numberOfTraitMethods.                  "instance-side methods that come from a trait"
metrics numberOfTraitClassMethods.             "class-side methods that come from a trait (e.g. the TraitedClass methods)"
metrics numberOfForeignExtensionMethods.       "instance-side extension methods from other packages"
metrics numberOfForeignExtensionClassMethods.  "class-side extension methods from other packages"
metrics numberOfTraitVariables.                "instance variables (slots) that come from a trait"
metrics numberOfTraitClassInstanceVariables.   "class instance variables (slots) that come from a trait"
metrics collectAll.          "all of the above as an MtMetricsResults (type #class)"
```

The method and variable counts cover only what the class's own package defines; what traits and other packages contribute is reported separately. A method that comes from a trait (`isFromTrait`) counts as a trait method whatever its package; any other method whose package is not the class's package is a foreign extension; a method that overrides a trait method is the class's own. A class without a package is compared as is. So on each side, `selectors size` = own + trait + foreign extension methods, and `instVarNames size` = own + trait variables. `numberOfClassVariables` is not affected by traits.

`on:` always measures a class, never a metaclass: passing `Point class` is the same as passing `Point`.

`depthInProject` walks up the superclass chain and counts superclasses only while each one's package is in the same project as the class's own package. It stops at the first superclass from another project, or at one without a package; a class without a package answers 0. A package's project is its name up to the first `-` (`Seaside-Core` → `Seaside`), or the whole name if it has no `-` (`Kernel` → `Kernel`). For example, `WAComponent`'s superclasses `WAPresenter`, `WAPainter` and `WAObject` are in Seaside, but `GRObject` is in Grease, so its `depthInProject` is 3. Unlike `inheritanceDepth`, it doesn't count the depth of the framework base classes a class builds on. `MtClassMetrics projectNameOf: 'Seaside-Core'` answers the project name.

### MtPackageMetrics

Size metrics for a single package. `on:` takes a `Package` instance.

```smalltalk
metrics := MtPackageMetrics on: 'MeteorScope-Core' asPackage.
metrics linesOfCode.               "total lines of code of all methods in the package, extension methods included"
metrics numberOfClasses.           "classes defined or extended in the package"
metrics numberOfMethods.           "methods (instance and class side) in the package, extension methods included"
metrics numberOfExtendedClasses.   "classes from other packages that the package extends (a class extended on both sides counts once)"
metrics numberOfExtensionMethods.  "extension methods (instance and class side) the package adds"
metrics collectAll.                "all of the above as an MtMetricsResults (type #package)"
```

`numberOfClasses` and `numberOfMethods` include extensions; subtract `numberOfExtendedClasses` / `numberOfExtensionMethods` to get the figures for defined classes and methods only.

### MtMethodMetrics

Metrics for a single compiled method. Simple metrics are computed directly; the rest delegate to dedicated analyzers (below).

```smalltalk
metrics := MtMethodMetrics on: (ClassA >> #methodA).
metrics linesOfCode.                 "approximate lines of code"
metrics numberOfArguments.           "number of arguments"
metrics numberOfTemporaryVariables.  "number of declared temps (| ... |), not counting arguments"
metrics nestingDepth.                "maximum block-nesting depth"
metrics numberOfIfTrueIfFalse.       "number of ifTrue:ifFalse: / ifFalse:ifTrue: sends"
metrics inheritedVariables.          "{varName -> inheritance depth} for inherited instance variables accessed"
"=> inheritedVariables example result: a Dictionary like {#superVarA -> 1. #superVarB -> 2}"
metrics collectAll.                  "all of the above as an MtMetricsResults (type #method)"
```

Also works on class-side methods (e.g. `ClassA class >> #methodA`).

### collectAll and MtMetricsResults

All facades inherit `#collectAll` from the abstract `MtMetrics`. It sends every message in the `metrics` method category and answers an `MtMetricsResults` holding the subject `type` (`#package`, `#class` or `#method`), the measured `subject` itself, and a `resultDict` keyed by metric selector.

```smalltalk
results := (MtClassMetrics on: OrderedCollection) collectAll.
results type.                 "#class"
results subject.              "OrderedCollection (the measured Package / Class / CompiledMethod)"
results resultDict.           "a Dictionary like {#numberOfMethods -> 10. #numberOfClassMethods -> 3. ...}"
results at: #numberOfMethods.
results children.             "nested results; empty for a standalone collectAll"
```

`children` is only filled by `MtMetricsCollector` (below), which links results into a tree.

### MtMeteorScorer

The meteor score of a class: a penalty score that is 0 when nothing stands out and grows with the size and complexity that make the class a good place to start refactoring. `MtMeteorScorer` scores every class of a group of packages: it collects them with `MtMetricsCollector` (below) and scores each class result with an `MtMeteorClassScorer`.

```smalltalk
scorer := MtMeteorScorer packageNameMatches: 'Soil*'.   "or packages: aCollectionOfPackages, or collector: aCollector"
scorer classScorers.           "one MtMeteorClassScorer per class result, in the collector's order"
"A class appears once for its defining package and once for each package extending it,
 so to rank whole classes, skip the extension parts (or key the results by package too)"
scorer classScorers
    reject: [ :each | each isExcludedFromScore or: [ each isExtension ] ]
    thenCollect: [ :each | each subject -> each score ].
scorer excludesExtensions: true.   "leave the extension parts out as #extension (they are scored by default)"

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
meteor isExcludedFromScore.    "true for traits and FFI type classes, and for extensions when the policy excludes them (score 0, empty breakdown)"
meteor exclusionReasons.       "e.g. #(#trait), #(#ffiType), #(#extension) or #()"
meteor isExtension.            "true if the package only extends the class: the extension part is scored"
meteor subject.                "the scored class"
meteor package.                "the package the class result was collected in"
meteor results.                "the class's MtMetricsResults; its children are the method results"
```

`classScorers` holds every class result of the collector, the excluded ones included, so the reason for each exclusion stays visible; a class in several packages appears once per package. The class scorers share the scorer's rules and exclusion policy. They are built on first use and rebuilt after `rules:`, `exclusion:`, `excludesExtensions:` or `ffiTypeRoots:`. Passing a metaclass to `classScorerOf:` or `classScorerOf:in:` scores its instance side.

Extensions: for a class a package only extends, the class scorer grades the extension part, i.e. the extension methods that package adds (the children of the extended class result; their number is that children size). Only the method rules apply: the class rules are skipped, because the class result values describe the whole class, not the extension part. The method exclusion rules apply to extension methods too, and methods other packages add to a class are never scored with it. An extension of a trait or an FFI type class is excluded as a whole (`#trait` / `#ffiType`). Extension scoring is on by default; `exclusion excludesExtensions: true` excludes every extension as a whole with `#extension`. The number of extended classes is the package metric `numberOfExtendedClasses`; it is not graded.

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

Points:

- Risk grades are `#low`, `#middle` and `#high` (`riskGradeOf:`), worth 1, 3 and 9 points. Beyond the high threshold, each doubling of it adds 3 (`3 * floor(log2(value / high))`), e.g. 14 arguments → 12.
- A class item earns the points of the class's value.
- A method item earns the points of the worst target method (overflow included) plus 0.5 for each other target method graded middle or high risk, capped at 9. One method may be penalized by several items. Among equally bad methods, the worst is the first in `targetMethods` order (instance side first, then by selector).
- Each item's points are multiplied by its rule's weight (1.0 by default); `score` is the sum of the items.
- Target methods are the children of the class result (the methods the package owns on the class, trait-provided methods excluded; for an extended class, the extension methods the package adds), minus those the exclusion policy rejects (see Score exclusions).

Each item is an `MtMeteorScoreRule` (item name, unit, value selectors, thresholds, weight). Its value selectors name metrics (the `metrics` category of `MtClassMetrics` / `MtMethodMetrics`) and are read from the class or method results; any other selector signals `KeyNotFound`. `MtMeteorScorer defaultRules` answers a fresh set; reweight or replace them with `rules` / `rules:`, e.g. `(scorer rules detect: [ :r | r name = #linesOfCode ]) weight: 2.0`. Each breakdown entry is an immutable `MtMeteorClassScoreEntry` or `MtMeteorMethodScoreEntry` (both subclasses of `MtMeteorScoreEntry`) with readers `ruleName`, `unit`, `value`, `riskGrade`, `points` and `weight`; method entries add `worstSelector`, `worstSide` and `otherMiddleOrHighRiskMethodsCount`. An entry's `asDictionary` holds only Symbols and Numbers, so it converts directly to STON or JSON.

To build rules of your own, use the factories `MtMeteorScorer classRule:selectors:thresholds:`, `classRule:selectors:thresholds:exemptsSharedPools:` and `methodRule:selectors:thresholds:`. `exemptsSharedPools` is false unless given; the default rules set it only for `classSideState`.

### Score exclusions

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
exclusion exclusionReasonsOfClass: ClassA in: aPackage.   "the same, followed by #extension when excludesExtensions is true and aPackage only extends ClassA"
exclusion isExcludedClass: ClassA in: aPackage.   "true if there is any such reason"
exclusion isExtension: ClassA in: aPackage.   "true if aPackage only extends ClassA"
exclusion excludesExtensions: true.   "exclude extension parts as a whole (default false: they are scored with the method rules)"
exclusion isFFIType: ClassA.           "#ffiType: subclass of ExternalStructure or FFIEnumeration (see ffiTypeRoots / ffiTypeRoots:)"
exclusion isSharedPool: ClassA.        "subclass of SharedPool: only its class-side state is exempt, so it is not an exclusion reason"

scorer exclusion: exclusion.           "use it for every class scorer; scorer ffiTypeRoots: { ... } changes the roots"
```

An excluded method is left out of method-level scoring only; it still counts toward its class's `numberOfMethods` / `numberOfClassMethods`. An excluded class is left out of scoring as a whole. A third class-level reason, `#extension`, applies to a class the package only extends (the class belongs to another package), but only when `excludesExtensions` is true; by default the extension part is scored with the method rules (see Meteor score). Table-driven methods (a large literal array plus a loop) are not excluded. The method rules also work on class-side methods.

### MtMeteorScoreReporter and MtMeteorScope

`MtMeteorScoreReporter` turns the class scorers of an `MtMeteorScorer` into a report: the classes worth refactoring first, sorted and ranked, with a summary of the score distribution, as a Dictionary, JSON or CSV. `MtMeteorScope` is a facade for the default workflow, meant to be called with `eval` from agent skills and hooks:

```smalltalk
(MtMeteorScope packageNameMatches: 'Seaside-*') reportJson.        "default filters: minScore 10"
(MtMeteorScope packageNameMatches: 'Soil*') reportCsvTo: 'soil-meteor.csv'.

scope := MtMeteorScope packages: { aPackage }.   "or on: aMeteorScorer"
scope scorer excludesExtensions: true.            "the facade is for the defaults; configure through scope scorer"
reporter := scope reporter.                        "an MtMeteorScoreReporter on scope scorer, created once and kept"
"or: reporter := MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'Soil*')"
(reporter worst: 20) reportJson.
reporter worst reportJsonTo: '/tmp/worst.json'.   "String path or FileReference; UTF-8, overwrites"
(reporter topPercent: 5) reportCsv.
(reporter minScore: 0) classScorers.               "every class scoring above 0, sorted"
reporter summary.                                  "classCount, zeroScoreRatio, p50..p99, max, minScoreCount, excluded..."
reporter asDictionary.
```

Filters (each answers a new reporter, so they chain; they combine with AND whatever order they are sent in):

- `minScore: n`: list scores >= n. Always on, 10 by default; `minScore: 0` turns it off.
- `worst: n`: at most the first n classes. `worst` alone is `worst: 20`.
- `topPercent: p`: scores at or above P(100 - p) of the whole population. Ties are all kept, so the list can be longer than p%.
- A class scoring 0 is never listed, whatever the filters.

Classes are sorted by score descending, then class name, then package name; `rank` is the 1-based position. A class a package extends is listed as its extension part (`isExtension` true), so a class can appear once per package. Excluded classes (traits, FFI type classes, `#extension` when extensions are excluded) are not listed; they go to `excluded` with their reasons.

The summary covers every class result that is not excluded (zero scores included), whatever the filters: `classCount`, `zeroScoreRatio`, `p50`, `p90`, `p95`, `p99`, `max`, `minScoreCount` (scores >= minScore), `excludedCount` and `excludedByReason`. Percentiles follow the survey script `simulate.py`: over the n scores sorted ascending, P(p) is the element at 0-based index floor(p * n / 100), clamped to n - 1 (not the textbook nearest rank: on 1..100, P50 is 51). With no classes, the ratio, the percentiles and `max` are `null`.

JSON (`reportJson` = `STONJSON toStringPretty: reporter asDictionary`) has the keys `target` (`packages`), `filters` (`minScore`, `worst`, `topPercent`), `rules` (`name`, `unit`, `thresholds`, `weight`), `summary`, `classes` (`rank`, `class`, `package`, `isExtension`, `score`, `breakdown`: rule name -> the entry's `asDictionary`, only the items with points > 0) and `excluded` (`class`, `package`, `reasons`). Symbols are written as strings.

CSV (`reportCsv`) has a header line, then one line per listed class: `rank,class,package,isExtension,score` followed by the points of each of the scorer's rules in the `MtMeteorScorer defaultRules` order (rules that are not default rules come last, in the scorer's order), `0.0` when the rule did not penalize the class. Fields are comma-separated and quoted as in RFC 4180, lines end with LF, booleans are `true` / `false`.

Scores, points, percentiles and `max` are rounded to one decimal in the output; filtering and statistics use the raw scores.

### MtMetricsCollector

Collects every metric for each package whose name matches a pattern, for every class in it, and for every method it owns, as a tree of `MtMetricsResults`.

```smalltalk
collector := MtMetricsCollector packageNameMatches: 'MeteorScope-*'.   "case-insensitive, * and # wildcards"
collector packageResults.    "one MtMetricsResults (type #package) per matching package, sorted by name"
collector allClassResults.   "class results of all packages (children of the package results)"
collector allMethodResults.  "method results of all classes (children of the class results)"
(collector allMethodResults detectMax: [ :each | each at: #linesOfCode ]) subject.
```

`collectPackages:` collects a collection of `Package`s you already hold (each package once, even if given twice); both it and `collectPackagesMatching:` replace earlier results. `resultsForClass: aClass in: aPackage` answers a single class result, with the methods `aPackage` owns on the class as children, without touching `packageResults` (a metaclass is replaced by its instance side).

```
package results   (subject: a Package)                   sorted by package name
 └─ class results  (subject: an instance-side Class)      sorted by class name
     └─ method results (subject: a CompiledMethod)        instance side, then class side, each sorted by selector
```

- The classes of a package are its `definedOrExtendedClasses`. For an extended class, the class metrics are those of `MtClassMetrics` (the class's own package's methods in `numberOfMethods` / `numberOfClassMethods`, other packages' extensions in `numberOfForeignExtensionMethods` / `numberOfForeignExtensionClassMethods`), but only the methods the package owns are its children. Likewise, methods other packages add to a class the package defines are not its children.
- Class-side methods sit under the instance-side class result; there are no metaclass results.
- Methods a class gets from a trait count toward its `numberOfTraitMethods` / `numberOfTraitClassMethods` (not `numberOfMethods` / `numberOfClassMethods`) and are not its children, since the trait's package owns them.
- A class shared by several matched packages appears once per package in `allClassResults`.

### MtNestingDepthAnalyzer

Used internally by `MtMethodMetrics>>#nestingDepth`. Maximum block-nesting depth of a method (`ifTrue:`, `whileTrue:`, `do:`, etc.).

```smalltalk
MtNestingDepthAnalyzer depthOf: (ClassA >> #methodA).
```

### MtIfTrueIfFalseAnalyzer

Used internally by `MtMethodMetrics>>#numberOfIfTrueIfFalse`. Number of `ifTrue:ifFalse:` / `ifFalse:ifTrue:` sends in a method, including nested ones. One-way `ifTrue:`/`ifFalse:` sends are not counted.

```smalltalk
MtIfTrueIfFalseAnalyzer countOf: (ClassA >> #methodA).
```

### MtInheritedVariableAccessAnalyzer

Used internally by `MtMethodMetrics>>#inheritedVariables`. Instance variables a method directly accesses that are declared on an ancestor class (not on the method's own class), with how many levels up the chain each is declared.

```smalltalk
MtInheritedVariableAccessAnalyzer inheritedVariablesOf: (ClassA >> #methodA).
"=> a Dictionary like {#superVarA -> 1. #superVarB -> 2}"
```

All of the above also work on class-side methods (e.g. `ClassA class >> #methodA`).

## Running tests

Via the `smalltalk-interop` MCP server: `run_package_test` with package name `MeteorScope-Tests`. Or, in the image, run each test class's suite, e.g.:

```smalltalk
MtClassMetricsTest suite run.
```
