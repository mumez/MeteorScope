# Design: Meteor score reporter (meteor-score 4/4)

Kanban issue: 1796308486532-meteor-score-4-4-パッケージ・プロジェクト単位のスコア一覧と要注意クラスの抽出.
The spec's 詳細仕様 (2026-12-11 合意) is followed. Where this design adds something the spec does not say, it is marked **(design decision)**.

Facts checked in the image (Pharo 14, read-only eval):

- `Dictionary` key order in `STONJSON toStringPretty:` is hash order. `OrderedDictionary` keeps insertion order and STON/STONJSON write it as a map (`'{"z":1,"a":2}'`).
- `STONJSON` writes `nil` as `null` and a Symbol as a string. `0.1 + 0.2` is written `0.30000000000000004`. `(x * 10) rounded / 10.0` gives clean values (`3.0`, `0.3`).
- `FileReference>>#writeStreamDo:` does **not** truncate an existing file. Writing `'x'` over a longer file leaves the old bytes behind, and reading it back raised `ZnInvalidUTF8`. So write with `ensureDelete` first. `writeStreamDo:` encodes UTF-8 (`'xé'` → 3 bytes). `'path' asFileReference` and `aFileReference asFileReference` both answer a FileReference. `FileSystem memory` works for tests.
- `MtMeteorScorer packageNameMatches: 'MeteorScope-Tests'` lists traits among `classScorers`, excluded with `#(#trait)`. Note that `Package named:` creates a new package; do not use it to look a package up. Use `self packageOrganizer packageNamed:` or `SomeClass package`.
- Symbol and String `<` / `<=` compare case-sensitively (`'Mtb' <= 'MtB'` is false). The reporter uses `<` / `<=` on names, as `MtMetricsCollector` does.
- simulate.py's percentile is `scores[min(n - 1, int(p / 100 * n))]` over the ascending scores. For p ∈ {50, 90, 95, 99} and every n ≤ 200000, `int(p / 100 * n)` equals the exact `(p * n) // 100` (checked in Python). The exact integer form therefore matches simulate.py for the summary percentiles. It can differ only through Python float artifacts for other p, e.g. `int(0.29 * 100) = 28`.

---

## 1. Packages and Baseline

| Package | New/changed | Contents |
|---|---|---|
| `MeteorScope-Core` | changed | new class `MtMeteorScope` (instVar `scorer`, no methods) |
| `MeteorScope-Scorer` | changed | `MtMeteorScope.extension.st` (class side `packageNameMatches:`, `packages:`, `collector:`; instance side `scorer`, `setScorer:`) |
| `MeteorScope-Reporter` | **new**, requires Scorer | `MtMeteorScoreReporter`, `MtMeteorScope.extension.st` (`reporter`, `reportJson`, `reportJsonTo:`, `reportCsv`, `reportCsvTo:`), `package.st` |
| `MeteorScope-Tests` | changed | `MtMeteorScoreReporterTest`, `MtMeteorScopeTest`, new empty-ish class `MtMeteorScoreReporterFixtureExtensionTarget` (see §7) |
| `MeteorScope-Tests-ReporterFixture` | **new**, requires Tests | the reporter fixture classes (§7) |
| `MeteorScope-Tests-PackageFixture` | untouched | |

`BaselineOfMeteorScope>>#baseline:`:

```smalltalk
spec for: #common do: [
	"Packages"
	spec
		package: 'MeteorScope-Core';
		package: 'MeteorScope-Scorer' with: [ spec requires: #('MeteorScope-Core') ];
		package: 'MeteorScope-Reporter' with: [ spec requires: #('MeteorScope-Scorer') ];
		package: 'MeteorScope-Tests' with: [ spec requires: #('MeteorScope-Core' 'MeteorScope-Scorer' 'MeteorScope-Reporter') ];
		package: 'MeteorScope-Tests-PackageFixture' with: [ spec requires: #('MeteorScope-Tests') ];
		package: 'MeteorScope-Tests-ReporterFixture' with: [ spec requires: #('MeteorScope-Tests') ].

	"Groups"
	spec
		group: 'Core' with: #('MeteorScope-Core');
		group: 'Scorer' with: #('MeteorScope-Scorer');
		group: 'Reporter' with: #('MeteorScope-Reporter');
		group: 'Tests' with: #('MeteorScope-Tests' 'MeteorScope-Tests-PackageFixture' 'MeteorScope-Tests-ReporterFixture');
		group: 'all' with: #('Core' 'Scorer' 'Reporter' 'Tests');
		group: 'default' with: #('Core' 'Scorer' 'Reporter') ]
```

Import order (absolute paths under `/home/mumez/git/MeteorScope.ab-1796308486532/src`): `BaselineOfMeteorScope`, `MeteorScope-Core`, `MeteorScope-Scorer`, `MeteorScope-Reporter`, `MeteorScope-Tests`, `MeteorScope-Tests-PackageFixture`, `MeteorScope-Tests-ReporterFixture`.

`MeteorScope-Tests` loads before the ReporterFixture package, but `MtMeteorScoreReporterTest` refers to fixture classes only at run time, so it compiles with undeclared-variable warnings until the fixture is imported. `MtMeteorScorerTest` already works this way with `MeteorScope-Tests-PackageFixture`. **(design decision)** To avoid the warnings altogether, the tests look the fixture classes up by name (`self class environment at: #MtMeteorScoreReporterFixtureAlpha`) and the fixture package through `self packageOrganizer packageNamed: 'MeteorScope-Tests-ReporterFixture'`.

---

## 2. `MtMeteorScope` (facade)

### Core: `src/MeteorScope-Core/MtMeteorScope.class.st`

```
Class {
	#name : 'MtMeteorScope',
	#superclass : 'Object',
	#instVars : [ 'scorer' ],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}
```

There are no methods in Core. The CRC class comment states that the class is a facade for the default meteor-score workflow and that its methods are extensions from MeteorScope-Scorer (creation, `scorer`) and MeteorScope-Reporter (`reporter`, `report*`). It also says: to change settings, configure `scope scorer` (rules, exclusion) or `scope reporter` (filters). Example:

```smalltalk
(MtMeteorScope packageNameMatches: 'Seaside-*') reportJson.
```

### Scorer extension: `src/MeteorScope-Scorer/MtMeteorScope.extension.st`

| Side | Selector | Category | Body |
|---|---|---|---|
| class | `packageNameMatches: aPattern` | `*MeteorScope-Scorer` | `^ self new setScorer: (MtMeteorScorer packageNameMatches: aPattern); yourself` |
| class | `packages: aCollectionOfPackages` | `*MeteorScope-Scorer` | same with `MtMeteorScorer packages:` |
| class | `collector: aCollector` | `*MeteorScope-Scorer` | same with `MtMeteorScorer collector:` |
| instance | `scorer` | `*MeteorScope-Scorer` | `^ scorer` |
| instance | `setScorer: aMeteorScorer` | `*MeteorScope-Scorer` | `scorer := aMeteorScorer` (**design decision**: an initializer is needed because Core has no methods; it follows the `setCollector:` style of `MtMeteorScorer`) |

### Reporter extension: `src/MeteorScope-Reporter/MtMeteorScope.extension.st` (instance side, category `*MeteorScope-Reporter`)

- `reporter` → `^ MtMeteorScoreReporter on: self scorer`. A **new** reporter with the default filters is answered on each send; no reporter is cached, since Core holds only `scorer`. Changes made through `scope scorer` (rules, exclusion) therefore show in the next `reportJson`.
- `reportJson` → `^ self reporter reportJson`
- `reportJsonTo: aFileOrPath` → `^ self reporter reportJsonTo: aFileOrPath`
- `reportCsv` → `^ self reporter reportCsv`
- `reportCsvTo: aFileOrPath` → `^ self reporter reportCsvTo: aFileOrPath`

---

## 3. `MtMeteorScoreReporter` (package MeteorScope-Reporter)

Superclass `Object`. InstVars: `scorer minScore worstCount topPercent breakdowns`.

### Instance creation / constants

- `MtMeteorScoreReporter class >> on: aMeteorScorer` → `^ self new setScorer: aMeteorScorer; yourself`.
- `class >> defaultMinScore` → `10` (category `constants`).
- `class >> defaultWorstCount` → `20` (category `constants`).
- `setScorer: aMeteorScorer` (`initialization`): sets `scorer`, `minScore := self class defaultMinScore`, and `breakdowns := IdentityDictionary new`. `worstCount` and `topPercent` stay nil, meaning the filter is not set.

### Filters (category `actions`). Each answers a **copy** and leaves the receiver as it was.

- `minScore: aNumber` → copy with `minScore := aNumber`. A negative number or a non-Number signals `Error` (`self error:`). `minScore: 0` turns the filter off.
- `worst: anInteger` → copy with `worstCount := anInteger`. Anything other than a positive Integer signals `Error`.
- `worst` → `^ self worst: self class defaultWorstCount`.
- `topPercent: aNumber` → copy with `topPercent := aNumber`. `aNumber` must satisfy `0 < aNumber <= 100`, otherwise `Error`.
- Filters combine with AND and are applied in a fixed order, whatever order they were sent in (see `classScorers`).
- Copies share `scorer` and the `breakdowns` cache (a plain `copy`, no `postCopy`). This is safe because the cache is keyed by MtMeteorClassScorer identity and a class scorer's breakdown depends only on itself. When the scorer rebuilds its class scorers after `rules:` / `exclusion:` / ..., the new objects simply miss the cache. **(design decision)**

Getters (`accessing`): `scorer`, `minScore`, `worstCount` (nil when not set), `topPercent` (nil when not set). The getter for N is `worstCount`, because `worst` with no argument is the filter.

### Scores (computed once per class scorer)

- `breakdownOf: aClassScorer` (`accessing`, public) → `^ breakdowns at: aClassScorer ifAbsentPut: [ aClassScorer breakdown ]`.
- `scoreOf: aClassScorer` (`accessing`, public) → `^ (self breakdownOf: aClassScorer) values inject: 0 into: [ :sum :each | sum + each points ]`. This mirrors `MtMeteorClassScorer>>#score` without recomputing the breakdown, and a test asserts that the two agree. Use the raw (unrounded) score for every comparison and statistic; round only for output.

### Ordering and population (`private` unless stated)

- `targetClassScorers` → `scorer classScorers reject: [ :each | each isExcludedFromScore ]`. This is the **population**: every non-excluded class result, extension parts included and zeros included.
- `excludedClassScorers` (`accessing`, public) → `scorer classScorers select: [ :each | each isExcludedFromScore ]`, sorted by class name and then package name.
- `classScorer: a precedes: b`, the comparator:
  ```smalltalk
  | scoreA scoreB |
  scoreA := self scoreOf: a. scoreB := self scoreOf: b.
  scoreA = scoreB ifFalse: [ ^ scoreA > scoreB ].
  a subject name = b subject name ifFalse: [ ^ a subject name < b subject name ].
  ^ a package name <= b package name
  ```
- `sorted: aCollectionOfClassScorers` → `aCollectionOfClassScorers asArray sorted: [ :a :b | self classScorer: a precedes: b ]`. The tests call it directly; see §8 for why.
- `sortedScores` → the ascending Array of the raw scores of `targetClassScorers`.

### Percentile (class side, category `actions`, public)

```smalltalk
MtMeteorScoreReporter class >> percentile: aNumber ofSorted: anAscendingSequence
	"simulate.py's method, not the textbook nearest rank: the element at 0-based index floor(p * n / 100), clamped to n - 1. Answer nil for an empty sequence."
	| n |
	n := anAscendingSequence size.
	n = 0 ifTrue: [ ^ nil ].
	^ anAscendingSequence at: ((aNumber * n / 100) floor min: n - 1) + 1
```

Integer or Fraction `p` uses exact arithmetic, which matches simulate.py's `int(p / 100 * n)` for p = 50/90/95/99 and every n ≤ 200000. Document the formula in the class comment, together with the note that Python float artifacts, e.g. `int(0.29 * 100) = 28`, are not reproduced.

### Filtered result

`classScorers` (`accessing`, public) answers an Array of MtMeteorClassScorer, already filtered and sorted:

```smalltalk
| threshold selected |
threshold := minScore.
topPercent ifNotNil: [
	threshold := threshold max: (self class percentile: 100 - topPercent ofSorted: self sortedScores) ].
selected := self sorted: (self targetClassScorers select: [ :each |
	| score | score := self scoreOf: each.
	score > 0 and: [ score >= threshold ] ]).
worstCount ifNotNil: [ selected := selected first: (worstCount min: selected size) ].
^ selected
```

- A zero score never shows (`score > 0`), even with `minScore: 0` or `topPercent: 100`.
- The `topPercent` threshold P(100-p) is taken over the whole population, zeros included. Ties at the threshold are all kept, so the list can be longer than p%.
- `worst:` takes a prefix of what the other filters left.
- Because every filter keeps a prefix of the same sorted order, **rank** = 1-based position in `classScorers`. It equals the class's position among all non-zero scores ≥ minScore, so ranks do not change when `worst:` / `topPercent:` are added.
- `rankOf:` is not needed. `asDictionary` uses `classScorers doWithIndex:`.

### Summary

`summary` (`accessing`, public) answers an `OrderedDictionary` with String keys in this order. It ignores `worst` / `topPercent` and uses `minScore` only for `minScoreCount`.

| key | value |
|---|---|
| `classCount` | `targetClassScorers size` (Integer) |
| `zeroScoreRatio` | `(zeroCount / classCount) asFloat`; `nil` when classCount = 0 **(design decision)** |
| `p50` `p90` `p95` `p99` | `percentile:ofSorted:` over `sortedScores`, rounded (§4); `nil` when empty |
| `max` | `sortedScores last`, rounded; `nil` when empty |
| `minScoreCount` | number of population scores `>= minScore`. When minScore is 0 this counts zero scores too, literally "score ≥ minScore" over the population. **(design decision)** |
| `excludedCount` | `excludedClassScorers size` |
| `excludedByReason` | `OrderedDictionary` reason String → count, over every reason of every excluded class scorer, so a class with `#(#trait #extension)` counts once in each. Keys in first-seen order over `excludedClassScorers` |

### Dictionary shape

`asDictionary` (`converting`, public). Every map is an `OrderedDictionary` with String keys; Symbols become Strings and points/scores are rounded (§4).

```
target:   { packages: [ <package name>, ... ] }        "scorer collector packageResults collect: [ :e | e subject name asString ] (collector order: by name)"
filters:  { minScore: <Number>, worst: <Integer|null>, topPercent: <Number|null> }
rules:    [ { name: String, unit: 'class'|'method', thresholds: [low, middle, high], weight: Number }, ... ]   "scorer rules, in order"
summary:  <summary above>
classes:  [ { rank: Integer, class: String, package: String, isExtension: Boolean, score: Number,
              breakdown: { <ruleName String>: <entry> , ... } }, ... ]
excluded: [ { class: String, package: String, reasons: [String, ...] }, ... ]   "excludedClassScorers order"
```

- `breakdown` keeps only entries with `points > 0`, in the order of `scorer rules`. Each entry is `entry asDictionary`, converted: keys become Strings, Symbol values become Strings, and the `points` value is rounded. The other values (value, weight, otherMiddleOrHighRiskMethodsCount) are as is. Method entries carry `worstSelector` / `worstSide` as Strings.
- The private helper `plainEntryDictionary: anEntry` does the conversion: build an `OrderedDictionary` from `anEntry asDictionary associations`, with keys in the order `unit value riskGrade points weight` and then `worstSelector worstSide otherMiddleOrHighRiskMethodsCount` if present. Iterate over a fixed key list and use `at:ifPresent:` rather than the hash order of `asDictionary`.

### JSON / CSV / files (category `actions`)

- `reportJson` → `^ STONJSON toStringPretty: self asDictionary`.
- `reportCsv` → a String.
  - Header: `rank,class,package,isExtension,score,` followed by one column per rule name in `scorer rules` order. With the default rules this is the `MtMeteorScorer defaultRules` order the spec asks for: `totalMethods,numberOfVariables,classSideState,depthInProject,linesOfCode,numberOfArguments,numberOfTemporaryVariables,nestingDepth,numberOfIfTrueIfFalse,numInheritedVariables`. Custom rules give their own columns. **(design decision)**
  - One row per `classScorers` element. The rule columns hold the points of that item (rounded); `0.0` when the item is not in the breakdown. Booleans are written `true` / `false`. Numbers go through `printShowingDecimalPlaces: 1` (`12.0`, `9.5`, `0.0`), rank as an Integer.
  - Every line, header and last line included, ends with LF (`Character lf`). Fields are separated by `,`.
  - `csvField: aString` (private), RFC 4180: if the field contains `,`, `"`, CR or LF, wrap it in `"` and double any embedded `"`; otherwise write it as is.
  - With no classes, the result is the header line only.
- `reportJsonTo: aFileOrPath` / `reportCsvTo: aFileOrPath` → `^ self write: self reportJson to: aFileOrPath` (resp. CSV).
- `write: aString to: aFileOrPath` (private):
  ```smalltalk
  | file |
  file := aFileOrPath asFileReference.
  file ensureDelete.   "writeStreamDo: does not truncate an existing file"
  file writeStreamDo: [ :stream | stream nextPutAll: aString ].   "UTF-8"
  ^ file
  ```
  It answers the FileReference. **(design decision)**

### Class comment (CRC)

The CRC comment covers these points:

- Responsibility: ordering, filters, ranks, summary, asDictionary / JSON / CSV / files.
- Collaborators: MtMeteorScorer, MtMeteorClassScorer, MtMeteorScoreEntry, STONJSON, FileReference.
- Public API: the selectors above.
- Example: the I/F snippets from the spec, with `worst` / `topPercent:`. The spec's `percentile: 95` is now `topPercent: 5`.
- The percentile formula, with the simulate.py note.
- The rule that zero-score classes never show.
- That copies share the cache.
- Internal Representation: every instVar.

---

## 4. Rounding

The private `round: aNumber` answers `(aNumber * 10) rounded / 10.0`, or `nil` for nil. It is applied to `score`, breakdown `points`, `p50`..`p99` and `max` in `asDictionary`, and the CSV prints these values with `printShowingDecimalPlaces: 1`. It is never applied to filtering or statistics. Do not use `roundTo: 0.1`, which produces values like `0.30000000000000004`.

---

## 5. README / CLAUDE.md updates

- **README**
  - Loading: add `MeteorScope-Reporter` and `MeteorScope-Tests-ReporterFixture` to the import list.
  - Package structure table: add `MeteorScope-Reporter` (`MtMeteorScoreReporter`, facade extensions) and `MeteorScope-Tests-ReporterFixture`. `MeteorScope-Core` now also holds the `MtMeteorScope` facade class. Groups now include `Reporter`, and `default` = Core + Scorer + Reporter.
  - New section `### MtMeteorScoreReporter and MtMeteorScope` after the MtMeteorScorer section, with a usage example:
    ```smalltalk
    (MtMeteorScope packageNameMatches: 'Seaside-*') reportJson.        "default filters: minScore 10"
    (MtMeteorScope packageNameMatches: 'Soil*') reportCsvTo: 'soil-meteor.csv'.
    scope := MtMeteorScope packages: { aPackage }.
    scope scorer excludesExtensions: true.                             "configure through scope scorer"
    reporter := scope reporter.                                         "a new MtMeteorScoreReporter on scope scorer"
    (reporter worst: 20) reportJson.
    reporter worst reportJsonTo: '/tmp/worst.json'.                    "String path or FileReference; UTF-8, overwrites"
    (reporter topPercent: 5) reportCsv.
    (reporter minScore: 0) classScorers.                                "every non-zero class, sorted"
    reporter summary.                                                   "classCount, zeroScoreRatio, p50..p99, max, minScoreCount, excluded..."
    reporter asDictionary.
    ```
    Also describe the filter semantics, the ordering and rank, the percentile formula (simulate.py), the JSON keys, the CSV columns and the rounding.
- **CLAUDE.md**
  - Import order list.
  - Architecture: add a bullet for the reporter and facade, including that `MtMeteorScope` is defined in Core with methods only as extensions in Scorer and Reporter.
  - Conventions: the `MeteorScope-Tests-ReporterFixture` package is measured by `MtMeteorScoreReporterTest` / `MtMeteorScopeTest`, and adding classes to it changes their expected values. It extends `MtMeteorScoreReporterFixtureExtensionTarget` in MeteorScope-Tests.
  - The Baseline groups line (`Reporter`, `default` = Core + Scorer + Reporter).

---

## 6. Expected values summary (fixture package scored with default rules)

Population: 12 class results; 1 excluded.

| # | Class (`MtMeteorScoreReporterFixture…`) | Part | Breakdown | Score |
|---|---|---|---|---|
| 1 | `Alpha` | defined | numberOfVariables 12 → high 9; numberOfArguments 14 (`args14:…`, instance) → 9+3 = 12 | **21** |
| 2 | `Bravo` | defined | numberOfArguments 14 (instance) → 12 | **12** |
| 3 | `Charlie` | defined | numberOfArguments 14 (**class side**, worstSide `'class'`) → 12 | **12** |
| 4 | `Delta` | defined | numberOfVariables 5 → low 1; numberOfArguments 7 → high 9 | **10** |
| 5 | `Echo` | defined | numberOfArguments 7 → 9 + spread 0.5 (one other 5-arg method, middle) | **9.5** |
| 6 | `ExtensionTarget` | **extension** (isExtension true) | numberOfArguments 7 (extension method) → 9 | **9** |
| 7 | `Hotel` | defined | classSideState 6 class vars → middle 3; numberOfArguments 4 → low 1 | **4** |
| 8 | `Foxtrot` | defined | numberOfArguments 5 → middle 3 | **3** |
| 9 | `Golf` | defined | numberOfArguments 4 → low 1 | **1** |
| – | `ZeroA` | defined | no methods | 0 |
| – | `ZeroB` | defined | 7-arg method that is literal-only (`^ 1`) → excluded method | 0 |
| – | `ZeroC` | defined | 3-arg method (below low) | 0 |
| excl. | `Trait` (a trait) | defined | would be 15 (28 args) but excluded `#(#trait)` | – |

Ascending scores (n = 12): `0 0 0 1 3 4 9 9.5 10 12 12 21`.

- `classCount` 12, `zeroScoreRatio` 0.25.
- `p50` = idx (50·12)//100 = 6 → **9.0**.
- `p90` = idx 10 → **12.0**.
- `p95` = idx 11 → **21.0**.
- `p99` = idx 11 → **21.0**.
- `max` **21.0**.
- `minScoreCount` (10) = **4**. With `minScore: 0` it is 12; with `minScore: 9.5` it is 5.
- `excludedCount` 1, `excludedByReason` {'trait' → 1}.

simulate.py gives the same indices: `int(0.5*12)=6`, `int(0.9*12)=10`, `int(0.95*12)=11`, `int(0.99*12)=11`.

---

## 7. Fixture classes

### In `MeteorScope-Tests`

One new class, so that the extension part has a counterpart with an equal score for the package tie test.

- `MtMeteorScoreReporterFixtureExtensionTarget` (superclass Object, category/package `MeteorScope-Tests`). Instance method `args7: a b: b c: c d: d e: e f: f g: g` (`^ a`) in category `examples`. Scored within its own package, this is 9; class rules give 0 (1 method, 0 vars).
- Check: no existing test scores or counts the whole MeteorScope-Tests package, so adding this class is safe.

### In `MeteorScope-Tests-ReporterFixture` (`package.st`: `Package { #name : 'MeteorScope-Tests-ReporterFixture' }`)

Every class is a direct subclass of Object with category/package `MeteorScope-Tests-ReporterFixture`, and every method is in category `examples` and returns its first argument (`^ a`), so none is literal-only. Each class has a short class comment stating its expected breakdown and score.

| Class | Vars | Methods |
|---|---|---|
| `MtMeteorScoreReporterFixtureAlpha` | 12 instVars (`varA`..`varL`) | `args14: a b: b c: c d: d e: e f: f g: g h: h i: i j: j k: k l: l m: m n: n` |
| `MtMeteorScoreReporterFixtureBravo` | – | `args14:b:c:d:e:f:g:h:i:j:k:l:m:n:` |
| `MtMeteorScoreReporterFixtureCharlie` | – | class side `classArgs14: a b: b … n: n` |
| `MtMeteorScoreReporterFixtureDelta` | 5 instVars (`varA`..`varE`) | `args7: a b: b c: c d: d e: e f: f g: g` |
| `MtMeteorScoreReporterFixtureEcho` | – | `args7:b:c:d:e:f:g:`, `args5: a b: b c: c d: d e: e` |
| `MtMeteorScoreReporterFixtureFoxtrot` | – | `args5:b:c:d:e:` |
| `MtMeteorScoreReporterFixtureGolf` | – | `args4: a b: b c: c d: d` |
| `MtMeteorScoreReporterFixtureHotel` | 6 classVars (`ClassVarA`..`ClassVarF`) | `args4:b:c:d:` |
| `MtMeteorScoreReporterFixtureZeroA` | – | none |
| `MtMeteorScoreReporterFixtureZeroB` | – | `literalArgs7: a b: b c: c d: d e: e f: f g: g` with body `^ 1` (literal-only → excluded) |
| `MtMeteorScoreReporterFixtureZeroC` | – | `args3: a b: b c: c` |
| `MtMeteorScoreReporterFixtureTrait` (`.trait.st`, `Trait { #name … }`) | – | `args28: a b: b … ` (28 args; would score 15) |
| `MtMeteorScoreReporterFixtureExtensionTarget.extension.st` | – | `{ #category : '*MeteorScope-Tests-ReporterFixture' }` instance method `extensionArgs7: a b: b c: c d: d e: e f: f g: g` (`^ a`) |

Notes:

- Hotel's 6 class variables also cover a class item: `classSideState`, which is not a SharedPool.
- Alpha's numberOfVariables is 12, the high threshold. The overflow needs 24, so it earns 9 and nothing more.
- Arg names must not clash with instVar names (Alpha / Delta use `varX`; args are single letters).
- The implementer must check each expected score in the image right after importing the fixture, e.g. `(MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'MeteorScope-Tests-ReporterFixture')) minScore: 0`. If a fixture scores differently from the table, fix the fixture rather than the expectations.

---

## 8. Test plan

Helper methods in `MtMeteorScoreReporterTest` (category `private`):

- `fixturePackage` → `self packageOrganizer packageNamed: 'MeteorScope-Tests-ReporterFixture'`.
- `scorer` → `MtMeteorScorer packages: { self fixturePackage }`.
- `reporter` → `MtMeteorScoreReporter on: self scorer`.
- `namesOf: aReporter` → `aReporter classScorers collect: [ :e | e subject name ]`.
- `fixtureName: suffix` → `'MtMeteorScoreReporterFixture', suffix`.

Class comments of both test classes describe the fixture (§6).

### MtMeteorScoreReporterTest

**Ordering and rank**

- `testClassScorersAreSortedByScoreThenClassName`: `(reporter minScore: 0)` names = Alpha, Bravo, Charlie, Delta, Echo, ExtensionTarget, Hotel, Foxtrot, Golf. Bravo before Charlie is the score tie broken by class name.
- `testPackageNameBreaksTiesOfTheSameClass`: own := `MtMeteorScorer classScorerOf: MtMeteorScoreReporterFixtureExtensionTarget` (MeteorScope-Tests, 9). ext := `MtMeteorScorer classScorerOf: … in: self fixturePackage` (9). Assert `reporter sorted: { ext. own }` = `{ own. ext }`, and that both scores are 9. This calls the private `sorted:` on purpose: collected class scorers already arrive in package-name order and the sort is stable, so only a reversed input shows the package tie-break.
- `testRanksStartAtOne`: `asDictionary` classes ranks = 1..n for `minScore: 0` (1..9) and default (1..4).
- `testRanksDoNotChangeWithWorst`: with `(reporter minScore: 0) worst: 3`, the ranks are 1, 2, 3 and the classes are Alpha, Bravo, Charlie.
- `testScoreOfMatchesClassScorer`: for every element of `scorer classScorers`, `reporter scoreOf: each` = `each score`.

**Filters**

- `testDefaultMinScoreIsTen`: `reporter minScore` = 10; the classes are Alpha, Bravo, Charlie, Delta (Delta = 10 is included at the boundary; Echo 9.5 is not).
- `testMinScore`: `minScore: 9.5` gives 5 classes, ending in Echo.
- `testMinScoreZeroStillHidesZeroScores`: `minScore: 0` gives 9 classes and none of the Zero classes.
- `testWorst`: `worst: 2` gives Alpha, Bravo. `worst` gives `worstCount` 20 and the 4 default classes. `worst: 100` with `minScore: 0` gives 9.
- `testTopPercent`: `topPercent: 10` gives Alpha, Bravo, Charlie: P90 = 12, and the ties make 3/12 > 10%. `topPercent: 5` gives Alpha. `(minScore: 0) topPercent: 50` gives 6 classes ending in ExtensionTarget. Default minScore with `topPercent: 50` gives 4. `(minScore: 0) topPercent: 100` gives 9 (zeros hidden).
- `testFiltersCombineWithAnd`: `((reporter minScore: 0) topPercent: 50) worst: 3` gives Alpha, Bravo, Charlie. Sending the same filters in another order gives the same result.
- `testFiltersAnswerCopies`: `r2 := reporter worst: 2` → `r2 ~~ reporter`, `reporter worstCount` is nil, `reporter classScorers size` = 4.
- `testInvalidFilterArguments`: `should: [ reporter worst: 0 ] raise: Error`, and likewise for `worst: -1`, `worst: 1.5`, `topPercent: 0`, `topPercent: 101`, `minScore: -1`.

**Excluded and extension**

- `testExcludedClassScorers`: one element, Trait, reasons `#(#trait)`. It never appears in `classScorers`, even with `minScore: 0`.
- `testExtensionPartIsListed`: the ExtensionTarget row has `isExtension` true and package `'MeteorScope-Tests-ReporterFixture'`.

**Percentile**

- `testPercentileFollowsSimulatePy`: on `(1 to: 100) asArray`, p50 → 51 (textbook nearest-rank would be 50), p99 → 100, p0 → 1, p100 → 100 (clamped). On `#(0 0 0 1 3 4 9 9.5 10 12 12 21)`, p50 → 9, p90 → 12, p95 → 21. An empty Array → nil.

**Summary**

- `testSummary`: classCount 12, zeroScoreRatio 0.25, p50 9.0, p90 12.0, p95 21.0, p99 21.0, max 21.0, minScoreCount 4, excludedCount 1, excludedByReason at: 'trait' = 1 (size 1).
- `testSummaryIgnoresWorstAndTopPercent`: `(reporter worst: 1) topPercent: 5` gives the same summary. `(reporter minScore: 9.5) summary at: 'minScoreCount'` = 5.
- `testSummaryKeysInOrder`: the keys are exactly `#('classCount' 'zeroScoreRatio' 'p50' 'p90' 'p95' 'p99' 'max' 'minScoreCount' 'excludedCount' 'excludedByReason')`.
- `testSummaryOfEmptyScope`: `MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'NoSuchPackageForMeteorScopeTests*')` → classCount 0; zeroScoreRatio, p50 and max nil; classScorers empty; excludedCount 0; `reportCsv` is the header line only; `reportJson` parses.

**asDictionary / JSON**

- `testAsDictionaryTopLevelKeys`: `#('target' 'filters' 'rules' 'summary' 'classes' 'excluded')`, in order.
- `testAsDictionaryTargetAndFilters`: target packages = `#('MeteorScope-Tests-ReporterFixture')`. Filters: minScore 10, worst nil, topPercent nil. After `worst: 2` / `topPercent: 5` they show 2 / 5.
- `testAsDictionaryRules`: 10 rules; the first is name `'totalMethods'`, unit `'class'`, thresholds `#(25 40 90)`, weight 1.0. All names and units are Strings, not Symbols.
- `testAsDictionaryClassRow`: the Alpha row has rank 1, class `'MtMeteorScoreReporterFixtureAlpha'`, package, isExtension false, score 21.0, and breakdown keys `#('numberOfVariables' 'numberOfArguments')`, in rules order. numberOfArguments has unit `'method'`, value 14, riskGrade `'high'`, points 12.0, weight 1.0, worstSelector `'args14:b:c:d:e:f:g:h:i:j:k:l:m:n:'`, worstSide `'instance'` and otherMiddleOrHighRiskMethodsCount 0. The Charlie row's worstSide is `'class'`. The Echo row's points are 9.5 and its otherMiddleOrHighRiskMethodsCount is 1.
- `testBreakdownOmitsZeroPoints`: use a scorer whose numberOfVariables rule has `weight: 0` (`scorer rules detect: … weight: 0`). The Alpha row's breakdown then lacks numberOfVariables and its score is 12.0.
- `testAsDictionaryHoldsNoSymbols`: recursively walk `asDictionary`. Every key is a String and no value is a Symbol.
- `testAsDictionaryExcluded`: `excluded` = one map {class: Trait name String, package, reasons: #('trait')}.
- `testRoundsToOneDecimal`: set the numberOfArguments rule's weight to `1/3` on the scorer and use `minScore: 0`. Echo's points are then (9 + 0.5) × 1/3 = 3.1666…. Assert that the JSON row shows `3.2` for both points and score, and that the CSV contains `3.2` but not `3.16`. Bravo's points are 4, shown as `4.0`.
- `testReportJson`: `STONJSON fromString: reporter reportJson` yields a classes size of 4 and a first class of Alpha with score 21.0. `reportJson` equals `STONJSON toStringPretty: reporter asDictionary`.

**CSV**

- `testReportCsvHeader`: the first line is `rank,class,package,isExtension,score,totalMethods,numberOfVariables,classSideState,depthInProject,linesOfCode,numberOfArguments,numberOfTemporaryVariables,nestingDepth,numberOfIfTrueIfFalse,numInheritedVariables`.
- `testReportCsvRows`: the default reporter has 5 lines (header + 4), each ending with LF; there is no CR, and the String ends with LF. Line 2 is `1,MtMeteorScoreReporterFixtureAlpha,MeteorScope-Tests-ReporterFixture,false,21.0,0.0,9.0,0.0,0.0,0.0,12.0,0.0,0.0,0.0,0.0`. With `minScore: 0`, the ExtensionTarget line has `true` and score `9.0`, and the Echo line has `9.5`.
- `testCsvFieldQuoting` (private helper): `csvField: 'a,b'` → `'"a,b"'`; `'say "hi"'` → `'"say ""hi"""'`; a String with LF is quoted; `'plain'` → `'plain'`.

**Files**

- `testReportJsonToFileReference`: `file := FileSystem memory / 'out.json'`. Write a longer String first, e.g. 10000 × `$x`. Then `reporter reportJsonTo: file` answers a FileReference, and `file contents` = `reporter reportJson`, which shows the old content was overwritten.
- `testReportCsvToPathString`: a unique name under `FileLocator temp` (`'mt-meteor-reporter-', UUID new asString, '.csv'`), passed as its `fullName` String. `file contents` = `reporter reportCsv`. Delete it in an `ensure:` block, or in `tearDown` with `ensureDelete`.
- `testReportWritesUtf8`: optional. Check that the CSV bytes decoded as UTF-8 equal `reportCsv`; the fixture names are ASCII, so a byte-length check against `reportCsv utf8Encoded size` suffices.

### MtMeteorScopeTest

- `testPackageNameMatches`: `scope := MtMeteorScope packageNameMatches: 'MeteorScope-Tests-ReporterFixture'`. `scope scorer` is an MtMeteorScorer whose collector packageResults subjects = `{ fixturePackage }`.
- `testPackages`: `MtMeteorScope packages: { fixturePackage }` → same.
- `testCollector`: `collector := MtMetricsCollector new collectPackages: { fixturePackage }; yourself`. `(MtMeteorScope collector: collector) scorer collector` is identical to `collector`.
- `testReporterIsFreshWithDefaults`: `scope reporter` is an MtMeteorScoreReporter, its scorer is identical to `scope scorer`, minScore is 10 and worstCount / topPercent are nil. Two sends answer different reporters.
- `testReportJson` / `testReportCsv`: equal `scope reporter reportJson` / `reportCsv`. The JSON contains the 4 default classes.
- `testReportJsonTo` / `testReportCsvTo`: through a memory FileReference; contents equal the report Strings.
- `testScorerSettingsShowInReports`: `scope scorer rules` numberOfArguments weight 2.0, then `scope reportJson` parsed shows Alpha's score as 33.0. Or use `scope scorer excludesExtensions: true` and check that the excluded list contains ExtensionTarget with reasons `#('extension')`, and excludedByReason extension = 1.
- `testCoreDefinesNoMethods`: `MtMeteorScope package name` = `'MeteorScope-Core'`. `(MtMeteorScope methods , MtMeteorScope class methods)` all have a package other than MeteorScope-Core: the `scorer`, `setScorer:` and creation methods are in MeteorScope-Scorer, and the report methods in MeteorScope-Reporter.

All of `MeteorScope-Tests` must pass. Existing tests (MtPackageMetricsTest, MtMetricsCollectorTest, MtMeteorScorerTest, …) do not change, because PackageFixture is untouched.

---

## 9. Implementation order

1. Core: `MtMeteorScope.class.st`.
2. Scorer: `MtMeteorScope.extension.st`.
3. Baseline and the new packages' `package.st` files.
4. Fixtures: the target class in Tests and the ReporterFixture package. Import them and check the §6 scores by eval.
5. TDD on `MtMeteorScoreReporter`, in this order: percentile → scoreOf/sorted → classScorers filters → summary → asDictionary → JSON → CSV → files.
6. Reporter extension on `MtMeteorScope` and `MtMeteorScopeTest`.
7. README, CLAUDE.md, class comments, and lint (`lint_tonel_smalltalk_from_file`) on every new or changed `.st` file.
