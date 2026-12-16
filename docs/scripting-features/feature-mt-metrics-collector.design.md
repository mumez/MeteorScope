# Design: MtMetricsCollector

Status: design only (nothing implemented). Branch `feature/mt-metrics-collector`.

## 1. Goal

```smalltalk
collector := MtMetricsCollector packageNameMatches: 'MeteorScope-*'.
collector packageResults.     "an OrderedCollection of MtMetricsResults (type #package), sorted by package name"
collector allClassResults.    "every class result of every package"
collector allMethodResults.   "every method result of every class of every package"
```

Every node is an `MtMetricsResults` made by the existing `MtMetrics >> collectAll`. Each node also records the object it measured (`subject`) and its nested results (`children`):

```
package results (MtPackageMetrics collectAll, subject: a Package)
 └─ class results (MtClassMetrics collectAll, subject: an instance-side Class)   one per definedOrExtendedClasses
     └─ method results (MtMethodMetrics collectAll, subject: a CompiledMethod)    only the methods the package owns, both sides
```

Out of scope: the meteor score, statistics, aggregation and export formats. The tree is shaped so that a later per-class score can take one class result and read its method results straight from `children`.

## 2. Facts verified in the running image (Pharo 14.0, build 792)

| Expression | Result |
|---|---|
| `'meteorscope-*' match: 'MeteorScope-Core'` | `true`. `String >> match:` is case-insensitive and works on Symbol package names. |
| `self packageOrganizer packages select: [:p \| 'meteorscope-*' match: p name]` | `MeteorScope-Tests`, `MeteorScope-Core`, `MeteorScope-Tests-PackageFixture`, in no fixed order. `BaselineOfMeteorScope` does not match. |
| `Package >> definedOrExtendedClasses` | `definedClasses \| extendedClasses`, a **Set** (unordered). |
| `Package >> extendedClasses` | already normalized with `instanceSide`, so a class extended only on its class side still shows up as its instance-side class. |
| `aPackage methodsForClass: aClass` / `methodsForClass: aClass classSide` | Answers only the methods *this package owns* on that side. For a defined class these are the defined methods, for an extended class the extension methods. Example: `'MeteorScope-Tests' asPackage methodsForClass: MtPackageMetricsFixtureExtensionTargetA` → empty, because the methods on that class belong to the fixture package. |
| `MtClassMetrics on: MtPackageMetricsFixtureExtensionTargetA` | `numberOfMethods 1`, `numberOfClassMethods 1`. The class has no methods of its own, so both counts come from the fixture package's extensions. This confirms that class metrics describe the whole class. |
| `(C >> #sel) == (C >> #sel)` | `true`, so `identicalTo:` can be used on method subjects in tests. |

## 3. Who fills a results object

**Decision: both, split by responsibility.**

- **`MtMetrics >> collectAll` sets `subject`** through `MtMetricsResults class >> for: aMetrics`, which already reads `aMetrics resultsType` and will also read `aMetrics subject`. Every facade knows its subject, so this does not depend on any context. Every `collectAll` result, including standalone ones, gains a subject. `type` and `resultDict` do not change, so all existing `collectAll` tests still pass unchanged.
- **The collector adds `children`** with `MtMetricsResults >> addChild:`. Which methods belong under a class depends on the package being collected: an extended class gets only that package's methods. Only the collector has that context. `collectAll` stays single-level: it does not recurse and its `children` stays empty. Making `MtPackageMetrics >> collectAll` recursive would change its cost and meaning for existing callers.

## 4. Changes to existing classes (MeteorScope-Core)

### 4.1 MtMetrics

| Message | Category | Notes |
|---|---|---|
| `subject` | `accessing` | `self subclassResponsibility`. The Package, Class or CompiledMethod measured. **Must not** be in `metrics`, otherwise `collectAll` would record it as a metric. |
| `collectAll` | `actions` | Code unchanged. It now gets a subject because `for:` sets it. |

Class comment: add `#subject` to Responsibility and Public API, and mention that `collectAll` fills `type`, `subject` and the metric values but never `children`, which the MtMetricsCollector adds.

### 4.2 Facades

| Class | New message (`accessing`) | Answers |
|---|---|---|
| `MtPackageMetrics` | `subject` | `self targetPackage` |
| `MtClassMetrics` | `subject` | `self targetClass` (always the instance side, because `on:` normalizes) |
| `MtMethodMetrics` | `subject` | `self targetMethod` (a class-side method stays as given, e.g. `A class >> #m`) |

Class comments: add `#subject` to Public API. Collaborators gain the note "MtMetricsResults: created with our #resultsType and #subject".

### 4.3 MtMetricsResults

New instance variables are `subject` and `children`, giving `type subject resultDict children`.

| Message | Category | Behavior |
|---|---|---|
| `MtMetricsResults class >> for: aMetrics` | `instance creation` | `^ self new type: aMetrics resultsType; subject: aMetrics subject; yourself` |
| `subject` | `accessing` | the measured Package / Class / CompiledMethod |
| `subject:` | `private` | setter used by `for:` |
| `children` | `accessing` | lazily `OrderedCollection new`. It is empty for method results and for any results made by `collectAll` alone. |
| `addChild: aResults` | `accessing` | `^ self children add: aResults` |

No parent back-pointer: the later score walks downward (class → methods), and a back-pointer would add a cycle for no current need. `type`, `resultDict`, `at:` and `at:put:` are unchanged.

**CRC class comment outline (MtMetricsResults)**
- Intro: "I hold the results of MtMetrics >> #collectAll for one subject, and optionally the results of the subjects nested under it, forming a tree: package → class → method."
- Responsibility: know the type and the subject. Hold metric values by selector. Hold child results: class results under a package result, method results under a class result.
- Collaborators: MtMetrics, which creates me via `#for:` and fills `type`, `subject` and the values. MtMetricsCollector, which links children via `#addChild:`.
- Public API: `for:`, `type`, `subject`, `resultDict`, `at:`, `at:put:`, `children`, `addChild:`.
- Example: a standalone `collectAll`, which has a subject and no children, and a class result from a collector whose children are method results.
- Internal Representation: `type`, `subject`, `resultDict`, `children` (an OrderedCollection of MtMetricsResults).

## 5. New class MtMetricsCollector (MeteorScope-Core)

```
Class { #name : 'MtMetricsCollector', #superclass : 'Object',
        #instVars : [ 'packageResults' ], #category/#package : 'MeteorScope-Core' }
```

### 5.1 Messages

| Message | Category | Behavior |
|---|---|---|
| `MtMetricsCollector class >> packageNameMatches: aPattern` | `instance creation` | `^ self new collectPackagesMatching: aPattern; yourself` |
| `collectPackagesMatching: aPattern` | `actions` | `self collectPackages: (self packagesMatching: aPattern)` |
| `collectPackages: aCollectionOfPackages` | `actions` | `packageResults := (aCollectionOfPackages asSortedCollection: [:a :b \| a name <= b name]) asOrderedCollection collect: [:each \| self resultsForPackage: each]`. The results replace any earlier ones. This is also the entry point for callers that already hold Package objects. |
| `packageResults` | `accessing` | `^ packageResults ifNil: [ OrderedCollection new ]` |
| `allClassResults` | `accessing` | `^ self packageResults flatCollect: [:each \| each children]` |
| `allMethodResults` | `accessing` | `^ self allClassResults flatCollect: [:each \| each children]` |
| `packagesMatching: aPattern` | `private` | `^ self packageOrganizer packages select: [:each \| aPattern match: each name]` |
| `resultsForPackage: aPackage` | `private` | `results := (MtPackageMetrics on: aPackage) collectAll`. Then, for each class in `self classesOf: aPackage`: `results addChild: (self resultsForClass: each in: aPackage)`. Answer `results`. |
| `resultsForClass: aClass in: aPackage` | `private` | `results := (MtClassMetrics on: aClass) collectAll`. Then, for each method in `self methodsOf: aClass in: aPackage`: `results addChild: (MtMethodMetrics on: each) collectAll`. Answer `results`. |
| `classesOf: aPackage` | `private` | `aPackage definedOrExtendedClasses` sorted by `name`. The Set is unordered, so sorting keeps the output deterministic. |
| `methodsOf: aClass in: aPackage` | `private` | `(self sortedBySelector: (aPackage methodsForClass: aClass)) , (self sortedBySelector: (aPackage methodsForClass: aClass classSide))`, i.e. instance side first, then class side, each sorted by selector |
| `sortedBySelector: methods` | `private` | `(methods asSortedCollection: [:a :b \| a selector <= b selector]) asArray` |

Nothing goes in the `metrics` category, because the collector is not an `MtMetrics`. `packageOrganizer` is available on Object in Pharo 12+, and `PackageOrganizer default` works too.

### 5.2 Rules for extended classes and class-side methods

1. **Classes per package**: `definedOrExtendedClasses`. This includes a class the package only extends, even if only on its class side, because `extendedClasses` normalizes to the instance side.
2. **Extended class results describe the whole class.** `MtClassMetrics` is not package-aware, so `numberOfMethods` and `numberOfClassMethods` count every method on the class, whichever package it belongs to. Its `children` hold **only the methods the requesting package owns**, so `children size` can be smaller than `numberOfMethods + numberOfClassMethods`.
3. **The reverse case also holds.** For a class the package defines, other packages may extend it. Those extension methods count in the class metrics but are not children here. They appear under the extending package's result for that class.
4. **Class-side methods** (`A class >> #m`) go under the instance-side class result, after the instance-side methods. No class result ever has a metaclass subject. The method result's own `subject` stays the class-side CompiledMethod, so `subject methodClass isMeta` tells the two sides apart.
5. **The same class can appear more than once.** A class appears under every matched package that defines or extends it, as separate class results with different children. `allClassResults` therefore has one entry per (package, class) pair, not one per class. `allMethodResults` has no duplicates, because each method belongs to exactly one package. The future meteor score must decide whether to merge entries per class or score each (package, class) pair. This is an open question for that feature and is intentionally not solved here.
6. **Packages with no classes** give a package result with empty `children`. A pattern that matches nothing gives empty `packageResults`, `allClassResults` and `allMethodResults`.

### 5.3 CRC class comment outline (MtMetricsCollector)

- Intro: "I collect every metric for each package whose name matches a wildcard pattern, for every class in it, and for every method it owns, and keep the results as a tree of MtMetricsResults: package → class → method."
- Responsibility:
  - Find the packages whose names match a case-insensitive `match:`-style pattern (`*`, `#`)
  - Collect package, class and method results with `MtMetrics >> collectAll`, and link them via `addChild:`
  - Answer the tree (`#packageResults`) and flat lists (`#allClassResults`, `#allMethodResults`) for later aggregation
  - **Extended classes**: a class the package only extends is included. Its results describe the whole class, but its children are only the methods this package owns, so `children size` may differ from the class's method counts. Likewise, methods other packages add to a class this package defines are not its children.
  - **Class side**: class-side methods are children of the instance-side class result. There are no metaclass results.
  - A class in several matched packages appears once per package in `#allClassResults`
- Collaborators: PackageOrganizer (packages), Package (`definedOrExtendedClasses`, `methodsForClass:`), MtPackageMetrics / MtClassMetrics / MtMethodMetrics (`collectAll`), MtMetricsResults (nodes, `addChild:`)
- Public API: `packageNameMatches:`, `collectPackagesMatching:`, `collectPackages:`, `packageResults`, `allClassResults`, `allMethodResults`
- Example:
  ```
  collector := MtMetricsCollector packageNameMatches: 'MeteorScope-*'.
  collector packageResults first subject.          "a Package"
  collector allClassResults first children.        "its method results"
  (collector allMethodResults detectMax: [:each | each at: #linesOfCode]) subject.
  ```
- Internal Representation: `packageResults`, an OrderedCollection of package-type MtMetricsResults sorted by package name, or nil before collecting

Ordering guarantee (document it and test it): packages are sorted by name. Classes are sorted by name. Methods come instance side first, then class side, each sorted by selector.

## 6. Other files

- **BaselineOfMeteorScope**: no change, because the class goes into the existing `MeteorScope-Core`.
- **Fixtures**: no change. Do **not** add classes or methods to `MeteorScope-Tests-PackageFixture`, which would change `MtPackageMetricsTest`. The new test class goes into `MeteorScope-Tests`. That changes `MeteorScope-Tests` counts, so tests must not assert exact counts for `MeteorScope-Tests`.

## 7. README changes

1. **Package structure** table: add the missing row `MeteorScope-Tests-PackageFixture | Fixture package measured by MtPackageMetricsTest and MtMetricsCollectorTest`. Update the import list to `BaselineOfMeteorScope`, `MeteorScope-Core`, `MeteorScope-Tests`, `MeteorScope-Tests-PackageFixture`.
2. Extend the "collectAll and MtMetricsResults" section to mention `results subject` (the measured Package / Class / CompiledMethod) and `results children`. `children` is empty for a standalone `collectAll` and is filled by MtMetricsCollector.
3. New section **`### MtMetricsCollector`**, placed after the facades and before the analyzers:
   ```smalltalk
   collector := MtMetricsCollector packageNameMatches: 'MeteorScope-*'.   "case-insensitive, * and # wildcards"
   collector packageResults.    "one MtMetricsResults (type #package) per matching package, sorted by name"
   collector allClassResults.   "class results of all packages (children of the package results)"
   collector allMethodResults.  "method results of all classes (children of the class results)"
   ```
   It includes a short tree diagram and these notes: classes are `definedOrExtendedClasses`. For an extended class the metrics describe the whole class, but only the package's own methods are its children. Class-side methods sit under the instance-side class. A class shared by several matched packages appears once per package.

## 8. Test plan

### 8.1 Fixture values (verified in the image)

Package `MeteorScope-Tests-PackageFixture`, resultDict:
`{linesOfCode 16. numberOfClasses 4. numberOfMethods 7. numberOfExtendedClasses 2. numberOfExtensionMethods 3}`

Class results, in name order. `inheritanceDepth` is 2 and every variable count is 0 in all four.

| Class (children order) | numberOfMethods | numberOfClassMethods | children (subjects, in order) |
|---|---|---|---|
| `MtPackageMetricsFixtureA` | 2 | 1 | `A>>#fourLineMethod:`, `A>>#twoLineMethod`, `A class>>#classMethod` |
| `MtPackageMetricsFixtureB` | 1 | 0 | `B>>#twoLineMethod` |
| `MtPackageMetricsFixtureExtensionTargetA` | 1 | 1 | `TargetA>>#instanceSideExtension`, `TargetA class>>#classSideExtension` |
| `MtPackageMetricsFixtureExtensionTargetB` | 1 | 0 | `TargetB>>#instanceSideExtension` |

Method results: all 7 have `nestingDepth 0`, `numberOfIfTrueIfFalse 0` and `inheritedVariables` an empty Dictionary. `A>>#fourLineMethod:` has `linesOfCode 4, numberOfArguments 1, numberOfTemporaryVariables 1`. The other six have `linesOfCode 2, numberOfArguments 0, numberOfTemporaryVariables 0`. The sum of `linesOfCode` is 16.

In package `MeteorScope-Tests`, `methodsForClass:` returns empty for both sides of `MtPackageMetricsFixtureExtensionTargetA`, while its class metrics stay `numberOfMethods 1, numberOfClassMethods 1`.

### 8.2 New `MtMetricsCollectorTest` (MeteorScope-Tests, category `tests`)

`setUp`: `collector := MtMetricsCollector packageNameMatches: 'MeteorScope-Tests-PackageFixture'`. Helper `classResultsNamed: aSymbol` (category `private`) answers the child whose `subject name = aSymbol`.

| Test | Asserts |
|---|---|
| `testPackageNameMatchesIsCaseInsensitive` | `'meteorscope-tests-PACKAGEFIXTURE'` gives 1 package result whose `subject` is `'MeteorScope-Tests-PackageFixture' asPackage` |
| `testPackageNameMatchesWildcard` | `'MeteorScope-Tests*'` gives package result subject names exactly `#(#'MeteorScope-Tests' #'MeteorScope-Tests-PackageFixture')`, in order, with no `MeteorScope-Core` |
| `testPackageNameMatchesNothing` | `'NoSuchPackageZZZ-*'` gives empty `packageResults`, `allClassResults` and `allMethodResults` |
| `testPackageResults` | `type = #package`. `resultDict` equals the package dict in 8.1. `children size = 4` |
| `testClassResultsAreSortedChildrenOfPackage` | the children's `subject name`s are, in order, `#(A B ExtensionTargetA ExtensionTargetB)` (full names). Every child has `type #class` |
| `testDefinedClassResults` | FixtureA `resultDict` equals `{numberOfMethods 2. numberOfVariables 0. inheritanceDepth 2. numberOfClassMethods 1. numberOfClassVariables 0. numberOfClassInstanceVariables 0}`. Children subjects are identical, in order, to `A>>#fourLineMethod:`, `A>>#twoLineMethod`, `A class>>#classMethod` |
| `testClassSideMethodsGoUnderInstanceSideClass` | no element of `allClassResults` has an `isMeta` subject. FixtureA's last child's `subject methodClass` is `MtPackageMetricsFixtureA class`. ExtensionTargetA's children include `TargetA class>>#classSideExtension` |
| `testExtendedClassOwnsOnlyPackageMethods` | ExtensionTargetA children are exactly `{TargetA>>#instanceSideExtension. TargetA class>>#classSideExtension}`. ExtensionTargetB children are exactly `{TargetB>>#instanceSideExtension}` |
| `testExtendedClassDescribesWholeClass` | With `'MeteorScope-Tests*'`, take the `MeteorScope-Tests` package result and the ExtensionTargetA child under it. Its `numberOfMethods` and `numberOfClassMethods` are both 1, but `children isEmpty`. Under `MeteorScope-Tests-PackageFixture`, the same class has 2 children. The class appears twice in `allClassResults`. |
| `testMethodResults` | `allMethodResults size = 7`. All have `type #method`. Their subjects as a Set equal `'MeteorScope-Tests-PackageFixture' asPackage methods asSet`. The `A>>#fourLineMethod:` result's `resultDict` equals `{linesOfCode 4. numberOfArguments 1. numberOfTemporaryVariables 1. nestingDepth 0. numberOfIfTrueIfFalse 0. inheritedVariables Dictionary new}` |
| `testMethodResultsHaveNoChildren` | every method result has empty `children` |
| `testAllClassResults` | `allClassResults size = 4`, equal to `packageResults first children` |
| `testMethodLinesOfCodeSumToPackageLinesOfCode` | `(allMethodResults inject: 0 into: [:sum :each \| sum + (each at: #linesOfCode)]) = 16 = (packageResults first at: #linesOfCode)`. This is the invariant later aggregation relies on. |
| `testCollectPackagesReplacesResults` | `collector collectPackages: #()` makes `packageResults` empty |

### 8.3 Additions to existing tests (backward compatibility and subject)

The existing `testCollectAll*` tests stay **unchanged** and must still pass. Add:

- `MtPackageMetricsTest >> testCollectAllSetsSubject`: `results subject` is identical to the fixture package, and `results children isEmpty`.
- `MtClassMetricsTest >> testCollectAllSetsSubject`: `(MtClassMetrics on: MtClassMetricsFixtureWithVariables) collectAll subject` is identical to the class. `children isEmpty`.
- `MtClassMetricsTest >> testCollectAllOnMetaclassSetsInstanceSideSubject`: `on: MtClassMetricsFixtureWithClassSideVariables class` gives the instance-side class as `subject`.
- `MtMethodMetricsTest >> testCollectAllSetsSubject`: subject is identical to the method, for one instance-side method and one class-side method. Use any existing fixture method, e.g. `MtPackageMetricsFixtureA class >> #classMethod`, or a method from the class-side fixture `MtMethodMetricsTest` already uses.
- Optional `MtMetricsResultsTest` with `testChildrenEmptyByDefault` and `testAddChild`, where `addChild:` appends in order and answers the child.

Run `run_package_test MeteorScope-Tests`. All existing and new tests must pass, and `MtPackageMetricsTest` values stay the same (16/4/7/2/3).

## 9. Implementation order (for the TDD step)

1. `MtMetrics >> subject` and the three facade `subject`s, plus `MtMetricsResults` `subject`, `children` and `addChild:`, driven by the 8.3 tests.
2. `MtMetricsCollector`, driven by the 8.2 tests.
3. Class comments (MtMetrics, the facades, MtMetricsResults, MtMetricsCollector) and the README (section 7).
4. Import order: `MeteorScope-Core`, `MeteorScope-Tests`, `MeteorScope-Tests-PackageFixture`, all with absolute paths under `/home/mumez/git/MeteorScope/src`.
