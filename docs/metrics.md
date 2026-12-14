# Metrics

MeteorScope measures packages, classes and methods through three facades, `MtPackageMetrics`, `MtClassMetrics` and `MtMethodMetrics` (package `MeteorScope-Core`). Each answers one message per metric, and `collectAll` answers them all at once; `MtMetricsCollector` collects them for whole packages as a tree. The meteor score built on these metrics is described in [meteor-score.md](meteor-score.md).

## MtClassMetrics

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

## MtPackageMetrics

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

## MtMethodMetrics

Metrics for a single compiled method. Simple metrics are computed directly; the rest delegate to dedicated [analyzers](#analyzers).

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

## collectAll and MtMetricsResults

All facades inherit `#collectAll` from the abstract `MtMetrics`. It sends every message in the `metrics` method category and answers an `MtMetricsResults` holding the subject `type` (`#package`, `#class` or `#method`), the measured `subject` itself, and a `resultDict` keyed by metric selector.

```smalltalk
results := (MtClassMetrics on: OrderedCollection) collectAll.
results type.                 "#class"
results subject.              "OrderedCollection (the measured Package / Class / CompiledMethod)"
results resultDict.           "a Dictionary like {#numberOfMethods -> 10. #numberOfClassMethods -> 3. ...}"
results at: #numberOfMethods.
results children.             "nested results; empty for a standalone collectAll"
```

`children` is only filled by [`MtMetricsCollector`](#mtmetricscollector), which links results into a tree.

## MtMetricsCollector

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

## Analyzers

The AST-walking method metrics delegate to stateless analyzer classes, each with a class-side convenience selector that walks the method's RB AST (`aCompiledMethod ast`).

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
