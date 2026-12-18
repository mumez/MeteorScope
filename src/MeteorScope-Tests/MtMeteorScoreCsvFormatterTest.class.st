"
I verify MtMeteorScoreCsvFormatter: the header and its rule columns in the MtMeteorScorer defaultRules order, one line per listed class with its rank, score and points, RFC 4180 quoting, LF line ends, rounding to one decimal and the output of an empty report.

See MtMeteorScoreReportTestCase for the fixture package and its scores.
"
Class {
	#name : 'MtMeteorScoreCsvFormatterTest',
	#superclass : 'MtMeteorScoreReportTestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScoreCsvFormatterTest >> csvOf: aReporter [
	^ (MtMeteorScoreCsvFormatter on: aReporter buildReport) format
]

{ #category : 'tests' }
MtMeteorScoreCsvFormatterTest >> testColumnsFollowDefaultRulesOrder [
	| scorer reversed |
	scorer := self scorer.
	scorer rules: scorer rules reversed.
	reversed := self csvOf: (MtMeteorScoreReporter on: scorer).
	self assert: reversed lines first equals: (self csvOf: self reporter) lines first.
	self assert: reversed equals: (self csvOf: self reporter)
]

{ #category : 'tests' }
MtMeteorScoreCsvFormatterTest >> testFieldQuoting [
	| formatter |
	formatter := MtMeteorScoreCsvFormatter new.
	self assert: (formatter field: 'plain') equals: 'plain'.
	self assert: (formatter field: 'a,b') equals: '"a,b"'.
	self assert: (formatter field: 'say "hi"') equals: '"say ""hi"""'.
	self assert: (formatter field: 'a' , String lf , 'b') equals: '"a' , String lf , 'b"'.
	self assert: (formatter field: 'a' , String cr , 'b') equals: '"a' , String cr , 'b"'
]

{ #category : 'tests' }
MtMeteorScoreCsvFormatterTest >> testFormatOfEmptyScope [
	| reporter csv |
	reporter := MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'NoSuchPackageForMeteorScopeTests*').
	csv := self csvOf: reporter.
	self assert: csv lines size equals: 1.
	self assert: csv last equals: Character lf.
	self assert: (self csvOf: (reporter topPercent: 5)) lines size equals: 1
]

{ #category : 'tests' }
MtMeteorScoreCsvFormatterTest >> testHeader [
	self
		assert: (self csvOf: self reporter) lines first
		equals: 'rank,class,package,isExtension,score,totalMethods,numberOfVariables,classSideState,depthInProject,linesOfCode,numberOfArguments,numberOfTemporaryVariables,nestingDepth,numberOfIfTrueIfFalse,numInheritedVariables'
]

{ #category : 'tests' }
MtMeteorScoreCsvFormatterTest >> testRoundsToOneDecimal [
	| scorer csv |
	scorer := self scorer.
	(self ruleNamed: #numberOfArguments of: scorer) weight: 1 / 3.
	csv := self csvOf: ((MtMeteorScoreReporter on: scorer) minScore: 0).
	self assert: (csv includesSubstring: ',3.2,').
	self deny: (csv includesSubstring: '3.16')
]

{ #category : 'tests' }
MtMeteorScoreCsvFormatterTest >> testRows [
	| csv lines |
	csv := self csvOf: self reporter.
	self deny: (csv includes: Character cr).
	self assert: csv last equals: Character lf.
	lines := csv lines.
	self assert: lines size equals: 5.
	self assert: (csv occurrencesOf: Character lf) equals: 5.
	self
		assert: lines second
		equals: '1,MtMeteorScoreReporterFixtureAlpha,MeteorScope-Tests-ReporterFixture,false,21.0,0.0,9.0,0.0,0.0,0.0,12.0,0.0,0.0,0.0,0.0'.
	lines := (self csvOf: (self reporter minScore: 0)) lines.
	self
		assert: (lines detect: [ :each | each includesSubstring: 'ExtensionTarget' ])
		equals: '6,MtMeteorScoreReporterFixtureExtensionTarget,MeteorScope-Tests-ReporterFixture,true,9.0,0.0,0.0,0.0,0.0,0.0,9.0,0.0,0.0,0.0,0.0'.
	self
		assert: (lines detect: [ :each | each includesSubstring: 'Echo' ])
		equals: '5,MtMeteorScoreReporterFixtureEcho,MeteorScope-Tests-ReporterFixture,false,9.5,0.0,0.0,0.0,0.0,0.0,9.5,0.0,0.0,0.0,0.0'
]
