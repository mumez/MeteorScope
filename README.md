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

Or import the packages directly into the image (e.g. via the `smalltalk-interop` MCP server's `import_package`, pointing at `src/`): `BaselineOfMeteorScope`, `MeteorScope-Core`, then `MeteorScope-Tests`.

## Package structure

| Package | Role |
|---|---|
| `BaselineOfMeteorScope` | Metacello baseline; defines the `Core`, `Tests`, `all`, and `default` groups |
| `MeteorScope-Core` | The metrics implementation |
| `MeteorScope-Tests` | SUnit tests and fixtures |

## Metrics

### MtClassMetrics

Size and inheritance metrics for a single class, covering both its instance side and its class side.

```smalltalk
metrics := MtClassMetrics on: OrderedCollection.
metrics numberOfMethods.     "methods defined directly on the class"
metrics numberOfVariables.   "instance variables declared directly on the class"
metrics inheritanceDepth.    "number of superclasses above the class"
metrics numberOfClassMethods.            "class methods defined directly on the class"
metrics numberOfClassVariables.          "class variables declared directly on the class"
metrics numberOfClassInstanceVariables.  "class instance variables declared directly on the class"
metrics collectAll.          "all of the above as an MtMetricsResults (type #class)"
```

`on:` always measures a class, never a metaclass: passing `Point class` is the same as passing `Point`.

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

All facades inherit `#collectAll` from the abstract `MtMetrics`. It sends every message in the `metrics` method category and answers an `MtMetricsResults` holding the subject `type` (`#package`, `#class` or `#method`) and a `resultDict` keyed by metric selector.

```smalltalk
results := (MtClassMetrics on: OrderedCollection) collectAll.
results type.                 "#class"
results resultDict.           "a Dictionary like {#numberOfMethods -> 10. #numberOfClassMethods -> 3. ...}"
results at: #numberOfMethods.
```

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
