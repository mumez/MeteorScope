# Meteor score survey: how the default thresholds were chosen

This document summarizes the survey behind the meteor score defaults: the item thresholds of `MtMeteorScorer class>>#defaultRules`, the points and aggregation, the exclusion rules, and the default `minScore` of 10. The score itself is described in [meteor-score.md](meteor-score.md) and the metrics in [metrics.md](metrics.md).

The survey ran in December 2026. Its collection and simulation scripts are not part of the repository; the method is described below so that it can be repeated.

## Corpus

- **Pharo**: a Pharo 14.0 image (build 792) with Roassal, Iceberg, NewTools and a set of development tools loaded: 438 packages, 7,909 classes and 95,029 methods before the exclusions below.
- **External projects**, loaded into the same image to check that the thresholds do not just reflect Pharo's own style: Soil, Seaside (with Grease, Javascript and JQuery from the same repository), Toplo, and Bloc (with Alexandrie and Album, as dependencies of Toplo). Together with Pharo: 547 packages and 11,164 classes after the exclusions.
- **Left out of the corpus**: test, example, demo, deprecated, fixture, help, mock and benchmark packages, `BaselineOf*` and `Manifest*` packages, MeteorScope itself, classes without a package, and generated code (the `Toplo-Imported-Icons-*` packages, whose thousands of SVG-returning methods would otherwise make one icon provider the worst class of all).
- Traits are not scored. Methods a class gets from a trait, and extension methods other packages add to it, are not counted in its `numberOfMethods` / `numberOfVariables` (this is how `MtClassMetrics` counts them).

## Method

1. Collect every metric for every class and method of the corpus with MeteorScope (`MtMetricsCollector`) and write them as CSV.
2. Compute the distribution of each metric: zero ratio, mean and standard deviation, and the P50 to P99 percentiles.
3. Choose low / middle / high thresholds from the percentiles, then adjust them by hand after looking at the classes and methods each threshold catches.
4. Simulate the score over the whole corpus with those thresholds, and check the score distribution, the classes each item penalizes, and the worst 30 classes. Repeat 3 and 4 until the worst classes and the size of the "worth a look" group make sense.
5. Repeat the simulation on each external project alone and on Pharo plus the external projects.

Two common ways of deriving thresholds were rejected:

- **Mean + standard deviation** is dragged by outliers. For example, the class-side state (class variables plus class instance variables) of one constants pool is 502, which inflates mean + sd of that metric to about P99.
- **Log-scale thresholds** (in the style of Lanza and Marinescu's *Object-Oriented Metrics in Practice*) fall below 1 for the metrics that are 0 for most methods, so they cannot be used as they are.

Thresholds are therefore percentiles with manual adjustment. Which population the percentiles are taken over depends on the metric:

- **Class metrics**: all classes.
- **Method metrics that are 0 for most methods** (temporaries, nesting, `ifTrue:ifFalse:`, inherited variables): non-zero values only. Over all methods, P80 to P97 collapse to 0 to 3 and do not separate anything.
- **`numberOfArguments`**: all methods. About half of the methods take arguments, and its P99 is 4 over all methods and over non-zero values alike.
- **`linesOfCode`**: LOC-weighted percentiles, i.e. the share of all code lines that sit in methods of at most that length. Short accessors are by far the most common methods, so unweighted percentiles describe them rather than the code a reader actually spends time in.

## Distributions

Pharo corpus (7,909 classes / 95,029 methods), first collection, before any exclusion.

Class metrics, all classes:

| Metric | Zero % | P80 | P90 | P95 | P97 | P99 | Max |
|---|---|---|---|---|---|---|---|
| `totalMethods` (instance + class side) | 5.7 | 18 | 31 | 48 | 64 | 106 | 915 |
| `numberOfVariables` | 51.2 | 2 | 4 | 6 | 8 | 12 | 37 |
| `classSideState` | 92.0 | 0 | 0 | 1 | 2 | 7 | 502 |
| `inheritanceDepth` | 0 | 5 | 6 | 7 | 7 | 9 | 11 |
| `depthInProject` | 34.6 | 2 | 3 | 4 | 4 | 5 | 9 |

Method metrics:

| Metric | Population | P80 | P90 | P95 | P97 | P99 | Max |
|---|---|---|---|---|---|---|---|
| `linesOfCode` | all methods | 6 | 9 | 13 | 17 | 27 | 1295 |
| `linesOfCode` | LOC-weighted | 16 | 25 | 40 | 57 | 105 | |
| `numberOfArguments` | all methods | 1 | 2 | 2 | 3 | 4 | 13 |
| `numberOfTemporaryVariables` | non-zero | 2 | 4 | 5 | 6 | 9 | 29 |
| `nestingDepth` | non-zero | 2 | 2 | 3 | 3 | 4 | 11 |
| `numberOfIfTrueIfFalse` | non-zero | 1 | 2 | 2 | 3 | 4 | 19 |
| `numInheritedVariables` | non-zero | 1 | 2 | 2 | 3 | 4 | 15 |

The smallest `linesOfCode` is 2 (the selector line counts), so a one-line accessor has 2 lines.

After methods from traits and extension methods from other packages stopped being counted as the class's own, `totalMethods` dropped by about a tenth: over Pharo plus the external projects (11,164 classes) its P90 / P95 / P99 became 25 / 39 / 90. `numberOfVariables` hardly moved (P90 / P95 / P99 stayed 4 / 6 / 12).

## Thresholds

A value at or above a threshold earns that risk grade.

| Item | Unit | Low | Middle | High | Basis |
|---|---|---|---|---|---|
| `totalMethods` | class | 25 | 40 | 90 | P90 / P95 / P99 after trait and extension methods were excluded (25 / 39 / 90) |
| `numberOfVariables` | class | 5 | 8 | 12 | P90 / P95 / P99 = 4 / 6 / 12, slightly relaxed |
| `classSideState` | class | 3 | 6 | 10 | 92% of the classes are 0, so percentiles say little; set by hand. SharedPool subclasses are exempt |
| `depthInProject` | class | 4 | 5 | 7 | P90 / P95 / P99 = 3 / 4 / 5, raised by one step for frameworks (see below) |
| `linesOfCode` | method | 20 | 25 | 50 | LOC-weighted P80 / P90 / P97 = 16 / 25 / 57; low raised to 20 (see below) |
| `numberOfArguments` | method | 4 | 5 | 7 | P99 = 4 over all methods and over non-zero values |
| `numberOfTemporaryVariables` | method | 5 | 7 | 10 | non-zero P95 / P97 / P99 = 5 / 6 / 9 |
| `nestingDepth` | method | 3 | 4 | 6 | non-zero P95 / P99 = 3 / 4 |
| `numberOfIfTrueIfFalse` | method | 3 | 4 | 6 | non-zero P97 / P99 = 3 / 4 |
| `numInheritedVariables` | method | 3 | 5 | 8 | non-zero P97 / P99 = 3 / 4 |

### Decisions behind the thresholds

- **`depthInProject` rather than `inheritanceDepth`.** Absolute depth is already 4 at the median, because every class inherits the `ProtoObject` / `Object` chain and the framework above it; its top classes are Morphic dialogs and Spec presenters, deep only because of their framework. `depthInProject` counts superclasses only within the class's own project (see [metrics.md](metrics.md#mtclassmetrics)), which measures the hierarchy the project's authors built themselves.
- **`depthInProject` at 4 / 5 / 7, not 3 / 4 / 6.** With 3 / 4 / 6 the external frameworks were dominated by this item: in Seaside, where `WAObject > WAPainter > WAPresenter > WAComponent` all belong to the project, 48% of the classes reached low risk just by subclassing a component, and the item made up 60% of all Seaside penalties (38% in Toplo). One step higher more than halved the classes penalized for depth (Pharo 1,305 → 588) and let classes penalized for their contents replace the merely deep ones among Seaside's worst. Lowering the weight or changing how depth is counted (e.g. skipping abstract classes) was considered and not chosen. A framework's deep hierarchy still costs some points, which is accepted as a real cost of understanding it.
- **`linesOfCode` low risk at 20, not 15.** Low risk is worth 1 point, so the choice only affects classes near the boundary: 15, 17 and 20 give the same worst 30 and change the classes scoring 10 or more by at most 6 (all at 10 to 10.5 points). What changes is how many classes get any point for method length: 1,523 at 15, 911 at 20. A value of 20 keeps the many classes with a 15- to 19-line method at 0, which keeps the score quiet when there is nothing to do.
- **`totalMethods` at 25 / 40 / 90, not 30 / 50 / 100.** The first thresholds were taken from a distribution that counted trait and extension methods as the class's own. Once they were excluded, the same rule (P90 / P95 / P99, rounded) gave 25 / 40 / 90. Classes that only looked large because of a trait (e.g. `GroupWindowMorph`, 205 → 25 own methods) or because other packages extend them (`ByteArray`) dropped out of the worst classes, and classes with 40 to 50 methods of their own came in.
- **`maxInheritedVariableDepth` is not graded.** Its top values are FFI structures and other deep framework hierarchies; the number of inherited variables a method touches (`numInheritedVariables`) is graded instead.

## Points and aggregation

- **Risk grades are worth 1, 3 and 9 points** (low, middle, high), so one high-risk value outweighs several borderline ones.
- **Overflow**: beyond the high threshold, each doubling of it adds 3 points, `3 * floor(log2(value / high))`. Without it, a class with 915 methods or a 1,295-line method scored the same as one just over the threshold; a linear overflow let such extremes dominate the score instead.
- **Method items are aggregated per class** as the points of the worst method (overflow included) plus 0.5 for each other method graded middle or high, with that spread capped at 9. The worst method shows where to start; the spread shows whether the problem is local or everywhere in the class. The cap applies to the spread only, so the overflow of the worst method is never cut off.
- **One method may be penalized by several items.** Length, nesting and temporaries are correlated, but a method that is long, deeply nested and full of temporaries is harder to change than one that is only long, so the overlap is kept.
- **All weights are 1.0.** Weights exist so that users can stress the items that matter in their code base ([meteor-score.md](meteor-score.md#rules-and-score-entries)); the survey found no reason to weight the defaults.

## Exclusions

Some code is large or complex for reasons a refactoring cannot address. These are left out of method-level scoring (they still count toward `totalMethods`):

| Rule | What it matches | Methods in the Pharo corpus | Why |
|---|---|---|---|
| Literal only | every statement is a literal, literal array or brace array of literals | 7,229 | data, not logic: e.g. a 1,295-line ISO country code table |
| No statements | empty or comment-only methods | 1,141 | `linesOfCode` counts comment lines, so a comment-only method scored as a 143-line method |
| Primitive | `<primitive: ...>` pragma | 586 | the signature is dictated by the VM; the fallback code is usually simulation code that does not run |
| FFI call | sends a selector beginning with `ffiCall` | 542 | the signature mirrors a C function |

Classes excluded as a whole: traits (scored through the classes that use them), and **FFI type classes** (subclasses of `ExternalStructure` and `FFIEnumeration`, 145 classes with 1,983 methods in Pharo), whose shape mirrors C declarations. **SharedPool subclasses** are exempt from `classSideState` only: nearly all of that item's outliers were constant pools (`SDL2Constants` with 502 class variables, `TextConstants`, ...), whose class variables are their whole point.

Considered and kept in the score:

- **Table-driven methods**, which build a large literal array and loop over it (e.g. a 246-line key table initializer). Telling them apart by the share of lines holding literals was too coarse: ordinary builder code with a symbol on every line looked the same. Penalizing them is legitimate anyway: they suggest splitting the data from the code that uses it.
- **Primitives with long fallback code**: excluded as primitives, since the fallback normally does not run.

With the exclusions, the worst classes stayed real code. Classes ranked high only because of data methods dropped (e.g. `PolymorphSystemSettings` from 38th to 160th, because of a 513-line logo method), and `Socket` dropped from 8th to 15th once its primitive signatures were no longer counted.

## Results

Score distribution with the final thresholds:

| Corpus | Classes | Score 0 | P95 | Score ≥ 10 |
|---|---|---|---|---|
| Pharo | 7,764 | 66.6% | 9 | 376 (4.8%) |
| Pharo + Soil, Seaside, Toplo | 9,562 | 66.3% | 9 | 418 (4.4%) |
| Soil | 233 | 63.5% | 9 | 9 (3.9%) |
| Seaside | 688 | 56.2% | 7 | 14 (2.0%) |
| Toplo | 877 | 71.4% | 6 | 19 (2.2%) |
| Bloc and its dependencies | 1,343 | 75.5% | 8.5 | 59 (4.4%) |

Over the whole corpus (11,164 classes), P50 = 0, P75 = 1, P90 = 4, P95 = 9, P99 = 22.5 and the maximum is 62 (`String`).

- **Two thirds of the classes score 0**, so a non-zero score already sets a class apart.
- **A score of 10 marks about the worst 5%** of a code base. This is the default `minScore` of the report: the classes worth looking at first, a few hundred in Pharo and a dozen or two in a mid-sized project.
- **The thresholds are not biased toward Pharo's own style.** Adding the external projects moves the P95 / P99 of each metric by 0 to 4, the external projects have no more classes at 10 or above than Pharo, and none of their classes enters the worst 30 of Pharo plus the external projects.
- **The worst classes match intuition**: large, old Morphic, graphics and kernel classes (`String`, `Form`, `SystemWindow`, `RubTextEditor`, `TableLayout`, `PNGReadWriter`, ...) in Pharo, and parsers, transactions and large widgets (`WAUrl`, `SoilTransaction`, `ToTabGroupElement`) in the external projects, each with breakdowns that name long, deeply nested methods or long argument lists.

## Limitations

- The corpus is Pharo and four Pharo projects in one image; other code bases may have different habits (for example, much deeper hierarchies in a framework). Weights and thresholds can be changed per scorer ([meteor-score.md](meteor-score.md#rules-and-score-entries)).
- `classSideState` thresholds are set by hand: the metric is 0 for more than 90% of the classes.
- The `minScore` of 10 is a percentile of the surveyed corpus, not a quality boundary; `topPercent:` ranks a code base against itself instead.
