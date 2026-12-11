"
I am the facade for the default meteor score workflow: name the packages to score, then ask for a report. I hold an MtMeteorScorer and define no methods in MeteorScope-Core; my methods are extensions, so that Core does not depend on the scoring and reporting packages.

Responsibility:
- Create a scope over the packages matching a name pattern, a collection of packages, or an MtMetricsCollector (extensions from MeteorScope-Scorer)
- Answer my MtMeteorScorer (#scorer, from MeteorScope-Scorer)
- Answer a new MtMeteorScoreReporter on my scorer and write its reports with the default filters (#reporter, #reportJson, #reportJsonTo:, #reportCsv, #reportCsvTo:, from MeteorScope-Reporter)
- I am for the default behaviour only: to change settings, configure #scorer (rules, exclusion policy) or use #reporter (filters such as #minScore:, #worst:, #topPercent:)

Collaborators:
- MtMeteorScorer: scores every class result of the collected packages
- MtMeteorScoreReporter: sorts, filters, summarizes and writes the scores of my scorer

Public API and Key Messages:
- MtMeteorScope class >> packageNameMatches: aPattern, packages: aCollectionOfPackages, collector: aCollector - a scope (MeteorScope-Scorer)
- #scorer - my MtMeteorScorer (MeteorScope-Scorer)
- #reporter - a new MtMeteorScoreReporter on my scorer with the default filters, answered on each send (MeteorScope-Reporter)
- #reportJson, #reportCsv - the reports as Strings; #reportJsonTo: aFileOrPath, #reportCsvTo: aFileOrPath - write them as UTF-8 (MeteorScope-Reporter)

Example:
  (MtMeteorScope packageNameMatches: 'Seaside-*') reportJson.
  scope := MtMeteorScope packages: { aPackage }.
  scope scorer excludesExtensions: true.
  (scope reporter worst: 20) reportCsvTo: 'worst.csv'.

Internal Representation:
- scorer - the MtMeteorScorer of the scope
"
Class {
	#name : 'MtMeteorScope',
	#superclass : 'Object',
	#instVars : [
		'scorer'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}
