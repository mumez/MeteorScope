"
I verify MtMeteorScoreReporter and the MtMeteorScoreReport it builds: the order of the listed class scorers (score descending, then class name, then package name), the filters #minScore:, #worst, #worst: and #topPercent: (combined with AND, answered as copies, zero scores never listed), the percentile method taken from simulate.py, the summary, the facts a report holds, that a report is a snapshot while the next #buildReport sees rules changed in place, and that #reportJson / #reportSimpleJson / #reportCsv and their file variants go through the formatters.

See MtMeteorScoreReportTestCase for the fixture package and its scores.
"
Class {
	#name : 'MtMeteorScoreReporterTest',
	#superclass : 'MtMeteorScoreReportTestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testClassScorersAreSortedByScoreThenClassName [
	self
		assert: (self namesOf: (self reporter minScore: 0))
		equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' 'Delta' 'Echo' 'ExtensionTarget' 'Hotel' 'Foxtrot' 'Golf' ))
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testDefaultMinScoreIsTen [
	| reporter |
	reporter := self reporter.
	self assert: reporter minScore equals: 10.
	self assert: reporter worstCount isNil.
	self assert: reporter topPercent isNil.
	self
		assert: (self namesOf: reporter)
		equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' 'Delta' ))
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testExcludedClassScorers [
	| report excluded |
	report := self reporter buildReport.
	excluded := report excludedClassScorers.
	self assert: excluded size equals: 1.
	self assert: excluded first subject equals: (self fixtureClass: 'Trait').
	self assert: (report exclusionReasonsOf: excluded first) asArray equals: #( #trait ).
	self assert: (report breakdownOf: excluded first) isEmpty.
	self assert: (report scoreOf: excluded first) equals: 0.
	self deny: ((self namesOf: (self reporter minScore: 0)) includes: (self fixtureName: 'Trait'))
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testFiltersAnswerCopies [
	| reporter worst |
	reporter := self reporter.
	worst := reporter worst: 2.
	self deny: worst identicalTo: reporter.
	self assert: worst worstCount equals: 2.
	self assert: reporter worstCount isNil.
	self assert: reporter buildReport classScorers size equals: 4.
	self assert: (reporter minScore: 0) minScore equals: 0.
	self assert: reporter minScore equals: 10.
	self assert: (reporter topPercent: 5) topPercent equals: 5.
	self assert: reporter topPercent isNil.
	self assert: worst scorer identicalTo: reporter scorer
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testFiltersCombineWithAnd [
	| expected |
	expected := self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' ).
	self assert: (self namesOf: (((self reporter minScore: 0) topPercent: 50) worst: 3)) equals: expected.
	self assert: (self namesOf: (((self reporter worst: 3) topPercent: 50) minScore: 0)) equals: expected.
	self assert: (self namesOf: (((self reporter topPercent: 50) worst: 3) minScore: 0)) equals: expected
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testInvalidFilterArguments [
	| reporter |
	reporter := self reporter.
	self should: [ reporter worst: 0 ] raise: Error.
	self should: [ reporter worst: -1 ] raise: Error.
	self should: [ reporter worst: 1.5 ] raise: Error.
	self should: [ reporter topPercent: 0 ] raise: Error.
	self should: [ reporter topPercent: 101 ] raise: Error.
	self should: [ reporter topPercent: 'a' ] raise: Error.
	self should: [ reporter minScore: -1 ] raise: Error.
	self should: [ reporter minScore: 'a' ] raise: Error
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testMinScore [
	| names |
	names := self namesOf: (self reporter minScore: 9.5).
	self assert: names size equals: 5.
	self assert: names last equals: (self fixtureName: 'Echo')
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testMinScoreZeroStillHidesZeroScores [
	| names |
	names := self namesOf: (self reporter minScore: 0).
	self assert: names size equals: 9.
	#( 'ZeroA' 'ZeroB' 'ZeroC' ) do: [ :each | self deny: (names includes: (self fixtureName: each)) ]
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testPackageNameBreaksTiesOfTheSameClass [
	"The extension part and the own part of the same class score the same, so the package name decides their order whatever order the records come in."

	| target own extension reporter |
	target := self fixtureClass: 'ExtensionTarget'.
	own := (MtMeteorScorer classScorerOf: target)
		       exclusion: self scoredExclusion;
		       yourself.
	extension := (MtMeteorScorer classScorerOf: target in: self fixturePackage)
		             exclusion: self scoredExclusion;
		             yourself.
	self assert: own score equals: 9.0.
	self assert: extension score equals: 9.0.
	self assert: own package name < extension package name.
	reporter := self reporter minScore: 0.
	{ { own. extension }. { extension. own } } do: [ :classScorers |
		| report |
		report := MtMeteorScoreReport
			          reporter: reporter
			          records: (classScorers collect: [ :each | MtMeteorClassScoreRecord of: each ]).
		self assert: report classScorers asArray equals: { own. extension } ]
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testPercentileFollowsSimulatePy [
	| report oneToHundred scores |
	report := MtMeteorScoreReport new.
	oneToHundred := (1 to: 100) asArray.
	self assert: (report percentile: 50 ofSorted: oneToHundred) equals: 51.
	self assert: (report percentile: 99 ofSorted: oneToHundred) equals: 100.
	self assert: (report percentile: 0 ofSorted: oneToHundred) equals: 1.
	self assert: (report percentile: 100 ofSorted: oneToHundred) equals: 100.
	scores := #( 0 0 0 1 3 4 9 9.5 10 12 12 21 ).
	self assert: (report percentile: 50 ofSorted: scores) equals: 9.
	self assert: (report percentile: 90 ofSorted: scores) equals: 12.
	self assert: (report percentile: 95 ofSorted: scores) equals: 21.
	self assert: (report percentile: 50 ofSorted: #(  )) isNil.
	self should: [ report percentile: -1 ofSorted: oneToHundred ] raise: Error.
	self should: [ report percentile: 101 ofSorted: oneToHundred ] raise: Error
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportCsvToPathString [
	| file reporter |
	reporter := self reporter.
	file := FileLocator temp / ('mt-meteor-reporter-' , UUID new asString , '.csv').
	[
	| answer |
	answer := reporter reportCsvTo: file fullName.
	self assert: answer asFileReference equals: file asFileReference.
	self assert: file contents equals: reporter reportCsv.
	self assert: file size equals: reporter reportCsv utf8Encoded size ] ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportExtensionFlag [
	| report |
	report := (self reporter minScore: 0) buildReport.
	self assert: (report isExtension: (self classScorerNamed: 'ExtensionTarget' in: report)).
	self deny: (report isExtension: (self classScorerNamed: 'Alpha' in: report))
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportHoldsTargetFiltersAndRules [
	| reporter report |
	reporter := ((self reporter worst: 2) topPercent: 5) minScore: 1.
	report := reporter buildReport.
	self assert: report packages asArray equals: { self fixturePackage }.
	self assert: report minScore equals: 1.
	self assert: report worstCount equals: 2.
	self assert: report topPercent equals: 5.
	self
		assert: (report rules collect: [ :each | each name ]) asArray
		equals: (reporter scorer rules collect: [ :each | each name ]) asArray.
	report rules with: reporter scorer rules do: [ :copy :rule | self deny: copy identicalTo: rule ]
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportIsASnapshot [
	"A report keeps the scores and rules it was built with, even when a rule is reweighted in place afterwards."

	| reporter report alpha |
	reporter := self reporter.
	report := reporter buildReport.
	(self ruleNamed: #numberOfArguments of: reporter scorer) weight: 0.
	self assert: report classScorers size equals: 4.
	alpha := self classScorerNamed: 'Alpha' in: report.
	self assert: (report scoreOf: alpha) equals: 21.
	self assert: (self ruleNamed: #numberOfArguments of: report) weight equals: 1.0.
	self assert: (report summary at: 'max') equals: 21
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportIsNotChangedThroughItsAccessors [
	"The rules, breakdowns and exclusion reasons a report answers are copies, so changing them does not break the snapshot."

	| report alpha trait json |
	report := (self reporter minScore: 0) buildReport.
	(self ruleNamed: #numberOfArguments of: report) weight: 0.
	report rules at: 1 put: nil.
	alpha := self classScorerNamed: 'Alpha' in: report.
	(report breakdownOf: alpha) removeKey: #numberOfArguments.
	trait := report excludedClassScorers first.
	(report exclusionReasonsOf: trait) at: 1 put: #changed.
	self assert: (self ruleNamed: #numberOfArguments of: report) weight equals: 1.0.
	self assert: report rules first name equals: #totalMethods.
	self assert: ((report breakdownOf: alpha) includesKey: #numberOfArguments).
	self assert: (report scoreOf: alpha) equals: 21.
	self assert: (report exclusionReasonsOf: trait) asArray equals: #( #trait ).
	json := report jsonFormatter dictionary.
	self assert: (((json at: 'rules') detect: [ :each | (each at: 'name') = 'numberOfArguments' ]) at: 'weight') equals: 1.0.
	self assert: ((self classRowNamed: 'Alpha' in: json) at: 'score') equals: 21.0
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportJsonAndCsvUseTheFormatters [
	| reporter |
	reporter := self reporter.
	self assert: reporter reportJson equals: (MtMeteorScoreJsonFormatter on: reporter buildReport) format.
	self assert: reporter reportCsv equals: (MtMeteorScoreCsvFormatter on: reporter buildReport) format
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportSimpleJson [
	| reporter parsed file |
	reporter := self reporter.
	self assert: reporter reportSimpleJson equals: (MtMeteorScoreJsonFormatter on: reporter buildReport) beSimple format.
	parsed := STONJSON fromString: reporter reportSimpleJson.
	self assert: parsed keys asSet equals: #( 'target' 'filters' 'summary' 'classes' ) asSet.
	self assert: (parsed at: 'classes') size equals: 4.
	file := FileSystem memory / 'simple.json'.
	self assert: (reporter reportSimpleJsonTo: file) equals: file.
	self assert: file contents equals: reporter reportSimpleJson
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportFormatters [
	| report json csv |
	report := self reporter buildReport.
	json := report jsonFormatter.
	self assert: json class equals: MtMeteorScoreJsonFormatter.
	self assert: json report identicalTo: report.
	self assert: json isFull.
	self deny: report jsonFormatter identicalTo: json.
	csv := report csvFormatter.
	self assert: csv class equals: MtMeteorScoreCsvFormatter.
	self assert: csv report identicalTo: report
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportJsonToFileReference [
	| file reporter answer |
	reporter := self reporter.
	file := FileSystem memory / 'out.json'.
	file writeStreamDo: [ :stream | stream nextPutAll: (String new: 10000 withAll: $x) ].
	answer := reporter reportJsonTo: file.
	self assert: answer equals: file.
	self assert: file contents equals: reporter reportJson.
	self deny: (file parent / 'out.json.tmp') exists
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportOfUnknownClassScorerSignals [
	| report stranger |
	report := self reporter buildReport.
	stranger := MtMeteorScorer classScorerOf: (self fixtureClass: 'Alpha').
	self should: [ report scoreOf: stranger ] raise: Error.
	self should: [ report breakdownOf: stranger ] raise: Error.
	self should: [ report isExtension: stranger ] raise: Error.
	self should: [ report exclusionReasonsOf: stranger ] raise: Error
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportToDirectoryIsRefused [
	| directory |
	directory := FileSystem memory / 'reports'.
	directory ensureCreateDirectory.
	self should: [ self reporter reportJsonTo: directory ] raise: Error.
	self should: [ self reporter reportCsvTo: directory ] raise: Error.
	self assert: directory isDirectory
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testRuleChangedInPlaceShowsInNextReport [
	"A rule reweighted in place does not reset the scorer's class scorers, so the reporter must not keep breakdowns between reports."

	| reporter report |
	reporter := self reporter.
	self assert: (self namesOf: reporter) equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' 'Delta' )).
	(self ruleNamed: #numberOfArguments of: reporter scorer) weight: 0.
	self assert: reporter buildReport classScorers isEmpty.
	self assert: (reporter buildReport summary at: 'max') equals: 9.
	report := (reporter minScore: 0) buildReport.
	self assert: (report scoreOf: (self classScorerNamed: 'Alpha' in: report)) equals: 9
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testScoreOfMatchesClassScorer [
	| report |
	report := (self reporter minScore: 0) buildReport.
	report classScorers , report excludedClassScorers do: [ :each |
		self assert: (report scoreOf: each) equals: each score ]
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testSummary [
	| summary |
	summary := self reporter buildReport summary.
	self assert: (summary at: 'classCount') equals: 12.
	self assert: (summary at: 'zeroScoreRatio') equals: 0.25.
	self assert: (summary at: 'p50') equals: 9.
	self assert: (summary at: 'p90') equals: 12.
	self assert: (summary at: 'p95') equals: 21.
	self assert: (summary at: 'p99') equals: 21.
	self assert: (summary at: 'max') equals: 21.
	self assert: (summary at: 'minScoreCount') equals: 4.
	self assert: (summary at: 'excludedCount') equals: 1.
	self assert: (summary at: 'excludedByReason') size equals: 1.
	self assert: ((summary at: 'excludedByReason') at: 'trait') equals: 1
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testSummaryIgnoresWorstAndTopPercent [
	self assert: ((self reporter worst: 1) topPercent: 5) buildReport summary equals: self reporter buildReport summary.
	self assert: ((self reporter minScore: 9.5) buildReport summary at: 'minScoreCount') equals: 5.
	self assert: ((self reporter minScore: 0) buildReport summary at: 'minScoreCount') equals: 12
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testSummaryKeysInOrder [
	self
		assert: self reporter buildReport summary keys asArray
		equals: #( 'classCount' 'zeroScoreRatio' 'p50' 'p90' 'p95' 'p99' 'max' 'minScoreCount' 'excludedCount' 'excludedByReason' )
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testSummaryOfEmptyScope [
	| reporter report summary |
	reporter := MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'NoSuchPackageForMeteorScopeTests*').
	report := reporter buildReport.
	summary := report summary.
	self assert: (summary at: 'classCount') equals: 0.
	self assert: (summary at: 'zeroScoreRatio') isNil.
	self assert: (summary at: 'p50') isNil.
	self assert: (summary at: 'max') isNil.
	self assert: (summary at: 'minScoreCount') equals: 0.
	self assert: (summary at: 'excludedCount') equals: 0.
	self assert: report classScorers isEmpty.
	self assert: report excludedClassScorers isEmpty
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testTopPercent [
	self
		assert: (self namesOf: (self reporter topPercent: 10))
		equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' )).
	self assert: (self namesOf: (self reporter topPercent: 5)) equals: (self namesOfSuffixes: #( 'Alpha' )).
	self
		assert: (self namesOf: ((self reporter minScore: 0) topPercent: 50))
		equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' 'Delta' 'Echo' 'ExtensionTarget' )).
	self assert: (self namesOf: (self reporter topPercent: 50)) size equals: 4.
	self assert: (self namesOf: ((self reporter minScore: 0) topPercent: 100)) size equals: 9
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testTopPercentOfEmptyScope [
	| reporter |
	reporter := (MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'NoSuchPackageForMeteorScopeTests*')) topPercent: 5.
	self assert: reporter buildReport classScorers isEmpty
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testWorst [
	| worst |
	self assert: (self namesOf: (self reporter worst: 2)) equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' )).
	worst := self reporter worst.
	self assert: worst worstCount equals: 20.
	self assert: (self namesOf: worst) size equals: 4.
	self assert: (self namesOf: ((self reporter minScore: 0) worst: 100)) size equals: 9
]
