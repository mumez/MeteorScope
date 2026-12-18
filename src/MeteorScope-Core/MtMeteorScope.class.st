"
I am the facade for the default meteor score workflow: name the packages to score, then ask for a report. I hold an MtMeteorScorer (and the reporter on it) and define no methods in MeteorScope-Core; my methods are extensions, so that Core does not depend on the scoring and reporting packages.

Responsibility:
- Create a scope over the packages matching a name pattern or a collection of packages, or on an MtMeteorScorer (extensions from MeteorScope-Scorer)
- Answer my MtMeteorScorer (#scorer, from MeteorScope-Scorer)
- Answer an MtMeteorScoreReporter on my scorer, created once and kept, and write its reports with the default filters (#reporter, #reportJson, #reportJsonTo:, #reportCsv, #reportCsvTo:, from MeteorScope-Reporter)
- I am for the default behaviour only: to change settings, configure #scorer (rules, exclusion policy) or use #reporter (filters such as #minScore:, #worst:, #topPercent:)

Collaborators:
- MtMeteorScorer: scores every class result of the collected packages
- MtMeteorScoreReporter: holds the filters and builds the reports (MtMeteorScoreReport) of my scorer, written by its formatters

Public API and Key Messages:
- MtMeteorScope class >> packageNameMatches: aPattern, packages: aCollectionOfPackages - a scope over a new MtMeteorScorer (MeteorScope-Scorer)
- MtMeteorScope class >> on: aMeteorScorer - a scope on an existing scorer (MeteorScope-Scorer)
- #scorer, #scorer: - my MtMeteorScorer; #scorer: also forgets the kept reporter (MeteorScope-Scorer)
- #reporter - the MtMeteorScoreReporter on my scorer with the default filters, created on the first send and kept; its filter messages answer copies, so it keeps the defaults (MeteorScope-Reporter)
- #reportJson, #reportCsv - the reports as Strings; #reportJsonTo: aFileOrPath, #reportCsvTo: aFileOrPath - write them as UTF-8 (MeteorScope-Reporter)

Example:
  (MtMeteorScope packageNameMatches: 'Seaside-*') reportJson.
  scope := MtMeteorScope packages: { aPackage }.
  scope scorer shouldExcludeExtensions: true.
  scope scorer shouldExcludeTestRelatedClasses: false.  ""score test classes too (excluded as #testRelated by default)""
  (scope reporter worst: 20) reportCsvTo: 'worst.csv'.

Internal Representation:
- scorer - the MtMeteorScorer of the scope
- reporter - the MtMeteorScoreReporter on scorer, or nil until #reporter is first sent (set by MeteorScope-Reporter)
"
Class {
	#name : 'MtMeteorScope',
	#superclass : 'Object',
	#instVars : [
		'scorer',
		'reporter'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}
