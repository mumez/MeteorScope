# MeteorScope

AI-ready Pharo code metrics tool for detecting refactoring points.

## Why MeteorScope?

### The problem

AI coding agents deliver features fast, but the quality of the code base as a whole tends to slip. Each task aims only at making its feature work, so branches and methods keep piling up in existing code, and nobody stops to tidy them.

### The solution

MeteorScope makes code quality visible across the whole code base with objective metrics. Run one [Agent Skill](#coding-agent-skill) and it goes from measurement to a concrete answer: which classes to refactor, in what order, and why. Make it a regular step in your AI workflow, and you can keep shipping features while keeping the code healthy.

MeteorScope combines package, class and method metrics into one penalty score per class, the **Meteor Score**: 0 when nothing stands out, higher the more problems pile up. Classes with the highest scores are where to start refactoring, for people and coding agents alike.

## Features

- **Metrics** for packages, classes (instance and class side) and methods: lines of code, numbers of methods, variables and arguments, nesting depth, `ifTrue:ifFalse:` count, inheritance depth within the project, inherited variable access, and more. See [docs/metrics.md](docs/metrics.md).
- **Meteor score** per class: ten graded items with thresholds calibrated on Pharo and several external projects ([docs/meteor-score-survey.md](docs/meteor-score-survey.md)), with a per-item breakdown that names the worst method.
- **Exclusion policy**: traits, FFI type classes, test-related classes (TestCase / TestSuite / TestResource subclasses and the classes of test packages such as `*-Tests`), and literal-only, empty, primitive and FFI-call methods are not penalized; classes a package only extends are scored on the methods it adds.
- **Reports**: ranked lists filtered by minimum score, worst N and top percent, a summary of the score distribution, as a Dictionary, JSON or CSV.
- **One-line facade**, `MtMeteorScope`, meant to be called with `eval` from agent skills and hooks.
- **Coding agent skill** (`meteor-scope`): ask your coding agent "where should I refactor?" and it measures the packages, ranks the classes and points out where to start, with concrete hints from the worst methods' source. You get refactoring starting points backed by measured data without reading or analyzing the metrics yourself. See [Coding agent skill](#coding-agent-skill).

## Installation

Requires Pharo 12 or later (developed and tested on Pharo 14.0; not yet verified on 12/13 images).

```smalltalk
Metacello new
	baseline: 'MeteorScope';
	repository: 'github://mumez/MeteorScope:main/src';
	load.
```

`load` loads the `default` group (`Core`, `Scorer`, `Reporter`). Use `load: 'all'` to add the tests and their fixture packages, or `load: 'Core'` for the metrics only.

## Typical usage

Score every package whose name matches a pattern and get the classes to look at first:

```smalltalk
(MtMeteorScope packageNameMatches: 'Seaside-*') reportJson.
(MtMeteorScope packageNameMatches: 'Soil*') reportCsvTo: 'soil-meteor.csv'.
```

`packageNameMatches:` is case-insensitive and accepts `*` and `#` wildcards; `MtMeteorScope packages: { aPackage }` takes packages you already hold. By default the report lists the classes scoring 10 or more (about the worst 5% of a typical code base), worst first. Each listed class carries its `rank`, `score` and a `breakdown` of the items that cost it points:

```json
{
	"rank" : 1,
	"class" : "MtMeteorScoreReporterFixtureAlpha",
	"package" : "MeteorScope-Tests-ReporterFixture",
	"isExtension" : false,
	"score" : 21.0,
	"breakdown" : {
		"numberOfVariables" : { "unit" : "class", "value" : 12, "riskGrade" : "high", "points" : 9.0, "weight" : 1.0 },
		"numberOfArguments" : { "unit" : "method", "value" : 14, "riskGrade" : "high", "points" : 12.0, "weight" : 1.0,
			"worstSelector" : "args14:b:c:d:e:f:g:h:i:j:k:l:m:n:", "worstSide" : "instance", "otherMiddleOrHighRiskMethodsCount" : 0 }
	}
}
```

The JSON also holds the `target` packages, the `filters` and `rules` in effect, a `summary` of the score distribution (`classCount`, `zeroScoreRatio`, `p50`...`p99`, `max`, ...) and the `excluded` classes with their reasons. The CSV has one line per listed class with its score and the points of each item. The formats are described in [docs/meteor-score.md](docs/meteor-score.md#json-and-csv).

## Coding agent skill

[`skills/meteor-scope/`](skills/meteor-scope/SKILL.md) is an [Agent Skill](https://docs.claude.com/en/docs/claude-code/skills) that lets a coding agent run MeteorScope for you. You do not need to evaluate or analyze the metrics yourself: just ask the agent, e.g. "Is there anything worth refactoring in the Soil packages?" or "Which classes in Seaside are the most complex?". The skill then

1. checks that MeteorScope is loaded in the connected Pharo image (and offers to load it if not),
2. decides the target packages from your request,
3. gets the Meteor Score report with `MtMeteorScope`,
4. reads the scores in the context of the score distribution,
5. looks at the source of the worst methods and answers with the classes to start refactoring from, the reasons backed by the measured values, and concrete refactoring hints.

The skill is read-only: it reports and advises, and changes code only if you ask for it afterwards.

It talks to the image through the `eval` (and `get_method_source`) tools of the [smalltalk-interop](https://github.com/mumez/smalltalk-dev-plugin) MCP server, so the agent must be connected to a running Pharo image.

Install it with the [GitHub CLI](https://cli.github.com/) (`gh skill`):

```bash
gh skill install mumez/MeteorScope                                   # project scope, choose the agent interactively
gh skill install mumez/MeteorScope --agent claude-code --scope user  # Claude Code, user scope
```

`gh skill update` picks up later versions of the skill.

## Package structure

| Package | Role |
|---|---|
| `BaselineOfMeteorScope` | Metacello baseline; defines the `Core`, `Scorer`, `Reporter`, `Tests`, `all`, and `default` (= `Core` + `Scorer` + `Reporter`) groups |
| `MeteorScope-Core` | The metrics implementation, plus the `MtMeteorScope` facade class (its methods are extensions from `MeteorScope-Scorer` and `MeteorScope-Reporter`) |
| `MeteorScope-Scorer` | The meteor score (`MtMeteorScorer`, `MtMeteorClassScorer`, the exclusion policy, the rules and score entries), built on `MtMetricsCollector` |
| `MeteorScope-Reporter` | The meteor score report (`MtMeteorScoreReporter`: filters; `MtMeteorScoreReport`: ordering, ranks, summary; `MtMeteorScoreJsonFormatter` / `MtMeteorScoreCsvFormatter`: JSON / CSV) and the report methods of `MtMeteorScope` |
| `MeteorScope-Tests` | SUnit tests and fixtures |
| `MeteorScope-Tests-PackageFixture` | Fixture package measured by `MtPackageMetricsTest` and `MtMetricsCollectorTest` |
| `MeteorScope-Tests-ReporterFixture` | Fixture package scored by the report tests (`MtMeteorScoreReporterTest`, `MtMeteorScoreJsonFormatterTest`, `MtMeteorScoreCsvFormatterTest`) and `MtMeteorScopeTest` |

## Detailed usage

### Reports

`scope reporter` answers an `MtMeteorScoreReporter`, created once and kept. Its filters each answer a new reporter, so they chain, and combine with AND. `buildReport` computes a new `MtMeteorScoreReport` on each send, a snapshot of the scores that the formatters write:

```smalltalk
scope := MtMeteorScope packageNameMatches: 'Soil*'.
reporter := scope reporter.
(reporter worst: 20) reportJson.                   "at most the first 20 classes"
reporter worst reportJsonTo: '/tmp/worst.json'.    "worst = worst: 20; String path or FileReference"
(reporter worst: 20) reportSimpleJson.             "compact JSON without rules and excluded (for agents)"
(reporter topPercent: 5) reportCsv.                "scores at or above P95 of the whole population"
report := (reporter minScore: 0) buildReport.     "an MtMeteorScoreReport"
report classScorers.                               "every class scoring above 0, sorted"
report summary.                                    "classCount, zeroScoreRatio, p50..p99, max, minScoreCount, excluded..."
report jsonFormatter dictionary.                   "the report as OrderedDictionaries, before JSON"
report csvFormatter format.                        "the same report as CSV"
```

### Scoring one class

```smalltalk
meteor := MtMeteorScorer classScorerOf: PNGReadWriter.   "scored within its own package"
meteor score.                                            "sum of the item points"
meteor breakdown.                                        "{item name -> score entry} for the penalized items only"
(meteor breakdown at: #linesOfCode) worstSelector.       "the longest method"
(meteor breakdown at: #linesOfCode) asDictionary.
meteor exclusionReasons.                                 "e.g. #(#trait), #(#testRelated) or #()"
```

`scope scorer` (or `MtMeteorScorer packageNameMatches:` / `packages:`) answers the scorer itself; `classScorers` holds one class scorer per class result, excluded ones included. See [docs/meteor-score.md](docs/meteor-score.md) for the items, how points are computed, and how extensions and exclusions are handled.

### Metrics

The metrics behind the score can be used on their own:

```smalltalk
(MtMethodMetrics on: OrderedCollection >> #add:) nestingDepth.
(MtClassMetrics on: OrderedCollection) collectAll.                 "an MtMetricsResults with every class metric"
(MtPackageMetrics on: 'MeteorScope-Core' asPackage) linesOfCode.
(MtMetricsCollector packageNameMatches: 'MeteorScope-*') allMethodResults.
```

| Subject | Metrics |
|---|---|
| Package (`MtPackageMetrics`) | `linesOfCode`, `numberOfClasses`, `numberOfMethods`, `numberOfExtendedClasses`, `numberOfExtensionMethods` |
| Class (`MtClassMetrics`) | `numberOfMethods`, `numberOfVariables`, `inheritanceDepth`, `depthInProject`, `numberOfClassMethods`, `numberOfClassVariables`, `numberOfClassInstanceVariables`, `numberOfTraitMethods`, `numberOfTraitClassMethods`, `numberOfForeignExtensionMethods`, `numberOfForeignExtensionClassMethods`, `numberOfTraitVariables`, `numberOfTraitClassInstanceVariables` |
| Method (`MtMethodMetrics`) | `linesOfCode`, `numberOfArguments`, `numberOfTemporaryVariables`, `nestingDepth`, `numberOfIfTrueIfFalse`, `inheritedVariables` |

What each metric counts, `collectAll` / `MtMetricsResults`, `MtMetricsCollector` and the analyzers are described in [docs/metrics.md](docs/metrics.md).

## Configuration

The facade uses the defaults; change settings through `scope scorer` and `scope reporter` (or build an `MtMeteorScorer` yourself and pass it with `MtMeteorScope on:`).

```smalltalk
scope := MtMeteorScope packageNameMatches: 'Soil*'.

"Weights and rules: scorer rules answers the MtMeteorScoreRule objects; rules: replaces them"
(scope scorer rules detect: [ :r | r name = #linesOfCode ]) weight: 2.0.
scope scorer rules: (MtMeteorScorer defaultRules reject: [ :r | r name = #depthInProject ]).
scope scorer rules: MtMeteorScorer defaultRules ,
	{ MtMeteorScorer methodRule: #linesOfCode selectors: #(#linesOfCode) thresholds: #(30 40 80) }.

"Exclusion policy"
scope scorer shouldExcludeExtensions: true.   "leave out classes a package only extends (scored by default)"
scope scorer shouldExcludeTestRelatedClasses: false.   "score test classes and test packages too (excluded by default)"
scope scorer ffiTypeRoots: { ExternalStructure. FFIEnumeration }.   "roots of the FFI type classes to exclude"
scope scorer exclusion: MtMeteorScoreExclusion new.                 "or replace the whole policy"

"Report filters (each answers a new reporter)"
((scope reporter minScore: 5) worst: 50) reportJson.
```

| Setting | Default |
|---|---|
| Item thresholds and weights | `MtMeteorScorer defaultRules`: ten items, all with weight 1.0 ([table](docs/meteor-score.md#items-thresholds-and-points), [rationale](docs/meteor-score-survey.md)) |
| `shouldExcludeExtensions:` | `false`: the methods a package adds to another package's class are scored |
| `shouldExcludeTestRelatedClasses:` | `true`: TestCase / TestSuite / TestResource subclasses, the classes of packages named `*-Tests*`, `*-Test`, `*Test-*` or `*Tests`, and the extensions such packages add are excluded as `#testRelated` |
| `ffiTypeRoots:` | `ExternalStructure` and `FFIEnumeration` |
| Reporter `minScore:` | 10 (always on; `minScore: 0` turns it off) |
| Reporter `worst:` / `topPercent:` | off (`worst` alone is `worst: 20`) |

Rules changed in place (such as `weight:`) take effect in the next report.

## Development

Sources are Tonel files under `src/`. To work on MeteorScope in an image, import the packages in dependency order: `BaselineOfMeteorScope`, `MeteorScope-Core`, `MeteorScope-Scorer`, `MeteorScope-Reporter`, `MeteorScope-Tests`, `MeteorScope-Tests-PackageFixture`, then `MeteorScope-Tests-ReporterFixture` (for example with the `smalltalk-interop` MCP server's `import_package`, pointing at `src/`).

Run the tests with `run_package_test` on `MeteorScope-Tests`, or in the image:

```smalltalk
MtClassMetricsTest suite run.
```

## License

MeteorScope is released under the [MIT License](LICENSE).
