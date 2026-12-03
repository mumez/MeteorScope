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

Or import the packages directly into the image (e.g. via the `smalltalk-interop` MCP server's `import_package`, pointing at `src/`): `BaselineOfMeteorScope`, `MeteorScope-Core`, `MeteorScope-Tests`, then `MeteorScope-Tests-PackageFixture`.

## Package structure

| Package | Role |
|---|---|
| `BaselineOfMeteorScope` | Metacello baseline; defines the `Core`, `Tests`, `all`, and `default` groups |
| `MeteorScope-Core` | The metrics implementation |
| `MeteorScope-Tests` | SUnit tests and fixtures |
| `MeteorScope-Tests-PackageFixture` | Fixture package measured by `MtPackageMetricsTest` and `MtMetricsCollectorTest` |

## Metrics

### MtClassMetrics

Size and inheritance metrics for a single class, covering both its instance side and its class side.

```smalltalk
metrics := MtClassMetrics on: OrderedCollection.
metrics numberOfMethods.     "methods defined directly on the class"
metrics numberOfVariables.   "instance variables declared directly on the class"
metrics inheritanceDepth.    "number of superclasses above the class"
metrics depthInProject.      "number of superclasses above the class within its own project"
metrics numberOfClassMethods.            "class methods defined directly on the class"
metrics numberOfClassVariables.          "class variables declared directly on the class"
metrics numberOfClassInstanceVariables.  "class instance variables declared directly on the class"
metrics collectAll.          "all of the above as an MtMetricsResults (type #class)"
```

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

### Score exclusions

`MtMethodMetrics` and `MtClassMetrics` also tell which subjects a score should not penalize, so that data or VM-specific code does not skew the size metrics. These are `testing` messages, not metrics: `collectAll` does not include them.

```smalltalk
metrics := MtMethodMetrics on: (ClassA >> #methodA).
metrics isExcludedFromScore.   "true if any rule below applies"
metrics exclusionReasons.      "the matching rules, e.g. #(#noStatements #primitive); empty if none"
metrics isLiteralOnly.         "#literalOnly: every statement (ignoring ^) is a literal, literal array, or brace array of literals (nesting allowed)"
metrics hasNoStatements.       "#noStatements: empty or comment-only method"
metrics isPrimitive.           "#primitive: has a <primitive: ...> pragma, even with fallback code"
metrics isFFICall.             "#ffiCall: sends a selector beginning with ffiCall"

metrics := MtClassMetrics on: ClassA.
metrics isExcludedFromScore.   "true for FFI type classes"
metrics exclusionReasons.      "#(#ffiType) or #()"
metrics isFFIType.             "#ffiType: subclass of ExternalStructure or FFIEnumeration (see ffiTypeRoots / ffiTypeRoots:)"
metrics isSharedPool.          "subclass of SharedPool: only its class-side state is exempt, so it is not in exclusionReasons"
```

An excluded method is meant to be left out of method-level scoring only; it still counts toward its class's `numberOfMethods` / `numberOfClassMethods`. An excluded class is left out of scoring as a whole. Table-driven methods (a large literal array plus a loop) are not excluded. The method rules also work on class-side methods.

### MtMetricsCollector

Collects every metric for each package whose name matches a pattern, for every class in it, and for every method it owns, as a tree of `MtMetricsResults`.

```smalltalk
collector := MtMetricsCollector packageNameMatches: 'MeteorScope-*'.   "case-insensitive, * and # wildcards"
collector packageResults.    "one MtMetricsResults (type #package) per matching package, sorted by name"
collector allClassResults.   "class results of all packages (children of the package results)"
collector allMethodResults.  "method results of all classes (children of the class results)"
(collector allMethodResults detectMax: [ :each | each at: #linesOfCode ]) subject.
```

`collectPackages:` collects a collection of `Package`s you already hold (each package once, even if given twice); both it and `collectPackagesMatching:` replace earlier results.

```
package results   (subject: a Package)                   sorted by package name
 └─ class results  (subject: an instance-side Class)      sorted by class name
     └─ method results (subject: a CompiledMethod)        instance side, then class side, each sorted by selector
```

- The classes of a package are its `definedOrExtendedClasses`. For an extended class, the class metrics describe the whole class, but only the methods the package owns are its children. Likewise, methods other packages add to a class the package defines are not its children.
- Class-side methods sit under the instance-side class result; there are no metaclass results.
- Methods a class gets from a trait count toward its `numberOfMethods` / `numberOfClassMethods` but are not its children, since the trait's package owns them.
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
