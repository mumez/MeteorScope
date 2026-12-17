"
I verify MtMeteorScoreReporter: the order of #classScorers (score descending, then class name, then package name) and the ranks, the filters #minScore:, #worst, #worst: and #topPercent: (combined with AND, answered as copies, zero scores never listed), the percentile method taken from simulate.py, #summary, #asDictionary, #reportJson, #reportCsv and the file output.

I score the MeteorScope-Tests-ReporterFixture package with the default rules. It is a test package, so #scorer sets shouldExcludeTestRelatedClasses: false (otherwise every class would be excluded as #testRelated). Its class results score (ascending) 0 0 0 1 3 4 9 9.5 10 12 12 21:
- MtMeteorScoreReporterFixtureAlpha 21, Bravo 12, Charlie 12 (class side), Delta 10, Echo 9.5, the extension part of MtMeteorScoreReporterFixtureExtensionTarget 9, Hotel 4, Foxtrot 3, Golf 1, ZeroA / ZeroB / ZeroC 0
- MtMeteorScoreReporterFixtureTrait is excluded (#trait)
So the summary is classCount 12, zeroScoreRatio 0.25, p50 9.0, p90 12.0, p95 21.0, p99 21.0, max 21.0, minScoreCount 4 and excludedCount 1. The fixture classes are looked up by name, because the fixture package is loaded after this one.
"
Class {
	#name : 'MtMeteorScoreReporterTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScoreReporterTest >> classRowNamed: aSuffix in: aDictionary [
	^ (aDictionary at: 'classes') detect: [ :each | (each at: 'class') = (self fixtureName: aSuffix) ]
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> collectStringsIn: anObject into: aCollection [
	anObject isDictionary ifTrue: [
		anObject keysAndValuesDo: [ :key :value |
			aCollection add: key.
			self collectStringsIn: value into: aCollection ].
		^ self ].
	(anObject isCollection and: [ anObject isString not ]) ifTrue: [
		anObject do: [ :each | self collectStringsIn: each into: aCollection ].
		^ self ].
	aCollection add: anObject
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> fixtureClass: aSuffix [
	^ self class environment at: (self fixtureName: aSuffix) asSymbol
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> fixtureName: aSuffix [
	^ 'MtMeteorScoreReporterFixture' , aSuffix
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> fixturePackage [
	^ self packageOrganizer packageNamed: 'MeteorScope-Tests-ReporterFixture'
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> namesOf: aReporter [
	^ (aReporter classScorers collect: [ :each | each subject name asString ]) asArray
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> namesOfSuffixes: anArray [
	^ anArray collect: [ :each | self fixtureName: each ]
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> reporter [
	^ MtMeteorScoreReporter on: self scorer
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> ruleNamed: aSymbol of: aScorer [
	^ aScorer rules detect: [ :each | each name = aSymbol ]
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> scorer [
	"The fixture package is a test package, so its classes are scored with shouldExcludeTestRelatedClasses: false."

	^ (MtMeteorScorer packages: { self fixturePackage })
		  shouldExcludeTestRelatedClasses: false;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreReporterTest >> scoredExclusion [
	^ MtMeteorScoreExclusion new
		  shouldExcludeTestRelatedClasses: false;
		  yourself
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testAsDictionaryClassRow [
	| alpha |
	alpha := (self reporter asDictionary at: 'classes') first.
	self assert: alpha keys asArray equals: #( 'rank' 'class' 'package' 'isExtension' 'score' 'breakdown' ).
	self assert: (alpha at: 'rank') equals: 1.
	self assert: (alpha at: 'class') equals: (self fixtureName: 'Alpha').
	self assert: (alpha at: 'package') equals: 'MeteorScope-Tests-ReporterFixture'.
	self deny: (alpha at: 'isExtension').
	self assert: (alpha at: 'score') equals: 21.0.
	self assert: (alpha at: 'breakdown') keys asArray equals: #( 'numberOfVariables' 'numberOfArguments' ).
	self assert: (((alpha at: 'breakdown') at: 'numberOfVariables') at: 'riskGrade') equals: 'high'
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testAsDictionaryMethodEntry [
	| arguments |
	arguments := ((self classRowNamed: 'Alpha' in: self reporter asDictionary) at: 'breakdown') at: 'numberOfArguments'.
	self
		assert: arguments keys asArray
		equals: #( 'unit' 'value' 'riskGrade' 'points' 'weight' 'worstSelector' 'worstSide' 'otherMiddleOrHighRiskMethodsCount' ).
	self
		assert: arguments values asArray
		equals: #( 'method' 14 'high' 12.0 1.0 'args14:b:c:d:e:f:g:h:i:j:k:l:m:n:' 'instance' 0 )
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testAsDictionaryMethodEntryEvidence [
	| dictionary charlie echo |
	dictionary := (self reporter minScore: 0) asDictionary.
	charlie := ((self classRowNamed: 'Charlie' in: dictionary) at: 'breakdown') at: 'numberOfArguments'.
	self assert: (charlie at: 'worstSide') equals: 'class'.
	echo := ((self classRowNamed: 'Echo' in: dictionary) at: 'breakdown') at: 'numberOfArguments'.
	self assert: (echo at: 'points') equals: 9.5.
	self assert: (echo at: 'otherMiddleOrHighRiskMethodsCount') equals: 1
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testAsDictionaryExcluded [
	| excluded |
	excluded := self reporter asDictionary at: 'excluded'.
	self assert: excluded size equals: 1.
	self assert: (excluded first at: 'class') equals: (self fixtureName: 'Trait').
	self assert: (excluded first at: 'package') equals: 'MeteorScope-Tests-ReporterFixture'.
	self assert: (excluded first at: 'reasons') asArray equals: #( 'trait' ).
	self assert: (excluded first at: 'reasons') first isSymbol not
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testAsDictionaryHoldsNoSymbols [
	| strings |
	strings := OrderedCollection new.
	self collectStringsIn: (self reporter minScore: 0) asDictionary into: strings.
	self assert: (strings anySatisfy: [ :each | each isString ]).
	self deny: (strings anySatisfy: [ :each | each isSymbol ])
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testAsDictionaryRules [
	| rules first |
	rules := self reporter asDictionary at: 'rules'.
	self assert: rules size equals: 10.
	first := rules first.
	self assert: first keys asArray equals: #( 'name' 'unit' 'thresholds' 'weight' ).
	self assert: (first at: 'name') equals: 'totalMethods'.
	self assert: (first at: 'unit') equals: 'class'.
	self assert: (first at: 'thresholds') asArray equals: #( 25 40 90 ).
	self assert: (first at: 'weight') equals: 1.0.
	self assert: (rules last at: 'unit') equals: 'method'.
	rules do: [ :each |
		self deny: (each at: 'name') isSymbol.
		self deny: (each at: 'unit') isSymbol ]
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testAsDictionaryTargetAndFilters [
	| dictionary filters |
	dictionary := self reporter asDictionary.
	self assert: ((dictionary at: 'target') at: 'packages') asArray equals: #( 'MeteorScope-Tests-ReporterFixture' ).
	filters := dictionary at: 'filters'.
	self assert: filters keys asArray equals: #( 'minScore' 'worst' 'topPercent' ).
	self assert: (filters at: 'minScore') equals: 10.
	self assert: (filters at: 'worst') isNil.
	self assert: (filters at: 'topPercent') isNil.
	filters := ((self reporter worst: 2) topPercent: 5) asDictionary at: 'filters'.
	self assert: (filters at: 'worst') equals: 2.
	self assert: (filters at: 'topPercent') equals: 5
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testAsDictionaryTopLevelKeys [
	self
		assert: self reporter asDictionary keys asArray
		equals: #( 'target' 'filters' 'rules' 'summary' 'classes' 'excluded' )
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testBreakdownOmitsZeroPoints [
	| scorer alpha |
	scorer := self scorer.
	(self ruleNamed: #numberOfVariables of: scorer) weight: 0.
	alpha := ((MtMeteorScoreReporter on: scorer) asDictionary at: 'classes') first.
	self assert: (alpha at: 'class') equals: (self fixtureName: 'Alpha').
	self assert: (alpha at: 'breakdown') keys asArray equals: #( 'numberOfArguments' ).
	self assert: (alpha at: 'score') equals: 12.0
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testClassScorersAreSortedByScoreThenClassName [
	self
		assert: (self namesOf: (self reporter minScore: 0))
		equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' 'Delta' 'Echo' 'ExtensionTarget' 'Hotel' 'Foxtrot' 'Golf' ))
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testCsvFieldQuoting [
	| reporter |
	reporter := self reporter.
	self assert: (reporter csvField: 'plain') equals: 'plain'.
	self assert: (reporter csvField: 'a,b') equals: '"a,b"'.
	self assert: (reporter csvField: 'say "hi"') equals: '"say ""hi"""'.
	self assert: (reporter csvField: 'a' , String lf , 'b') equals: '"a' , String lf , 'b"'.
	self assert: (reporter csvField: 'a' , String cr , 'b') equals: '"a' , String cr , 'b"'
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
	| excluded |
	excluded := self reporter excludedClassScorers.
	self assert: excluded size equals: 1.
	self assert: excluded first subject equals: (self fixtureClass: 'Trait').
	self assert: excluded first exclusionReasons asArray equals: #( #trait ).
	self deny: ((self namesOf: (self reporter minScore: 0)) includes: (self fixtureName: 'Trait'))
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testExtensionPartIsListed [
	| row |
	row := self classRowNamed: 'ExtensionTarget' in: (self reporter minScore: 0) asDictionary.
	self assert: (row at: 'isExtension').
	self assert: (row at: 'package') equals: 'MeteorScope-Tests-ReporterFixture'.
	self assert: (row at: 'score') equals: 9.0
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testFiltersAnswerCopies [
	| reporter worst |
	reporter := self reporter.
	worst := reporter worst: 2.
	self deny: worst identicalTo: reporter.
	self assert: worst worstCount equals: 2.
	self assert: reporter worstCount isNil.
	self assert: reporter classScorers size equals: 4.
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
	"Collected class scorers already arrive in package name order and the sort is stable, so only a reversed input shows the package name tie-break."

	| target own extension reporter |
	target := self fixtureClass: 'ExtensionTarget'.
	own := (MtMeteorScorer classScorerOf: target)
		       exclusion: self scoredExclusion;
		       yourself.
	extension := (MtMeteorScorer classScorerOf: target in: self fixturePackage)
		             exclusion: self scoredExclusion;
		             yourself.
	reporter := self reporter.
	self assert: (reporter scoreOf: own) equals: 9.0.
	self assert: (reporter scoreOf: extension) equals: 9.0.
	self assert: (reporter sorted: { extension. own }) asArray equals: { own. extension }.
	self assert: (reporter sorted: { own. extension }) asArray equals: { own. extension }
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testPercentileFollowsSimulatePy [
	| reporter oneToHundred scores |
	reporter := MtMeteorScoreReporter new.
	oneToHundred := (1 to: 100) asArray.
	self assert: (reporter percentile: 50 ofSorted: oneToHundred) equals: 51.
	self assert: (reporter percentile: 99 ofSorted: oneToHundred) equals: 100.
	self assert: (reporter percentile: 0 ofSorted: oneToHundred) equals: 1.
	self assert: (reporter percentile: 100 ofSorted: oneToHundred) equals: 100.
	scores := #( 0 0 0 1 3 4 9 9.5 10 12 12 21 ).
	self assert: (reporter percentile: 50 ofSorted: scores) equals: 9.
	self assert: (reporter percentile: 90 ofSorted: scores) equals: 12.
	self assert: (reporter percentile: 95 ofSorted: scores) equals: 21.
	self assert: (reporter percentile: 50 ofSorted: #(  )) isNil.
	self should: [ reporter percentile: -1 ofSorted: oneToHundred ] raise: Error.
	self should: [ reporter percentile: 101 ofSorted: oneToHundred ] raise: Error
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testRanksDoNotChangeWithWorst [
	| classes |
	classes := ((self reporter minScore: 0) worst: 3) asDictionary at: 'classes'.
	self assert: (classes collect: [ :each | each at: 'rank' ]) asArray equals: #( 1 2 3 ).
	self
		assert: (classes collect: [ :each | each at: 'class' ]) asArray
		equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' ))
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testRanksStartAtOne [
	self
		assert: (((self reporter minScore: 0) asDictionary at: 'classes') collect: [ :each | each at: 'rank' ]) asArray
		equals: (1 to: 9) asArray.
	self
		assert: ((self reporter asDictionary at: 'classes') collect: [ :each | each at: 'rank' ]) asArray
		equals: (1 to: 4) asArray
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportCsvHeader [
	self
		assert: self reporter reportCsv lines first
		equals: 'rank,class,package,isExtension,score,totalMethods,numberOfVariables,classSideState,depthInProject,linesOfCode,numberOfArguments,numberOfTemporaryVariables,nestingDepth,numberOfIfTrueIfFalse,numInheritedVariables'
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportCsvRows [
	| csv lines |
	csv := self reporter reportCsv.
	self deny: (csv includes: Character cr).
	self assert: csv last equals: Character lf.
	lines := csv lines.
	self assert: lines size equals: 5.
	self assert: (csv occurrencesOf: Character lf) equals: 5.
	self
		assert: lines second
		equals: '1,MtMeteorScoreReporterFixtureAlpha,MeteorScope-Tests-ReporterFixture,false,21.0,0.0,9.0,0.0,0.0,0.0,12.0,0.0,0.0,0.0,0.0'.
	lines := (self reporter minScore: 0) reportCsv lines.
	self
		assert: (lines detect: [ :each | each includesSubstring: 'ExtensionTarget' ])
		equals: '6,MtMeteorScoreReporterFixtureExtensionTarget,MeteorScope-Tests-ReporterFixture,true,9.0,0.0,0.0,0.0,0.0,0.0,9.0,0.0,0.0,0.0,0.0'.
	self
		assert: (lines detect: [ :each | each includesSubstring: 'Echo' ])
		equals: '5,MtMeteorScoreReporterFixtureEcho,MeteorScope-Tests-ReporterFixture,false,9.5,0.0,0.0,0.0,0.0,0.0,9.5,0.0,0.0,0.0,0.0'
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
MtMeteorScoreReporterTest >> testReportJson [
	| reporter json parsed |
	reporter := self reporter.
	json := reporter reportJson.
	self assert: json equals: (STONJSON toStringPretty: reporter asDictionary).
	parsed := STONJSON fromString: json.
	self assert: (parsed at: 'classes') size equals: 4.
	self assert: ((parsed at: 'classes') first at: 'class') equals: (self fixtureName: 'Alpha').
	self assert: ((parsed at: 'classes') first at: 'score') equals: 21.0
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
MtMeteorScoreReporterTest >> testReportToDirectoryIsRefused [
	| directory |
	directory := FileSystem memory / 'reports'.
	directory ensureCreateDirectory.
	self should: [ self reporter reportJsonTo: directory ] raise: Error.
	self should: [ self reporter reportCsvTo: directory ] raise: Error.
	self assert: directory isDirectory
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testRuleChangedInPlaceShowsInNextRequest [
	"A rule reweighted in place does not reset the scorer's class scorers, so the reporter must not keep breakdowns between requests."

	| reporter |
	reporter := self reporter.
	self assert: (self namesOf: reporter) equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' 'Delta' )).
	(self ruleNamed: #numberOfArguments of: reporter scorer) weight: 0.
	self assert: reporter classScorers isEmpty.
	self assert: (reporter summary at: 'max') equals: 9.0.
	self assert: ((reporter minScore: 0) scoreOf: (reporter scorer classScorers detect: [ :each | each subject = (self fixtureClass: 'Alpha') ])) equals: 9.0
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testReportCsvColumnsFollowDefaultRulesOrder [
	| scorer reporter |
	scorer := self scorer.
	scorer rules: scorer rules reversed.
	reporter := MtMeteorScoreReporter on: scorer.
	self assert: reporter reportCsv lines first equals: self reporter reportCsv lines first.
	self assert: reporter reportCsv equals: self reporter reportCsv
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testRoundsToOneDecimal [
	| scorer reporter row csv |
	scorer := self scorer.
	(self ruleNamed: #numberOfArguments of: scorer) weight: 1 / 3.
	reporter := (MtMeteorScoreReporter on: scorer) minScore: 0.
	row := self classRowNamed: 'Echo' in: reporter asDictionary.
	self assert: (row at: 'score') equals: 3.2.
	self assert: (((row at: 'breakdown') at: 'numberOfArguments') at: 'points') equals: 3.2.
	row := self classRowNamed: 'Bravo' in: reporter asDictionary.
	self assert: (row at: 'score') equals: 4.0.
	self assert: (reporter reportJson includesSubstring: '3.2').
	self deny: (reporter reportJson includesSubstring: '3.16').
	csv := reporter reportCsv.
	self assert: (csv includesSubstring: ',3.2,').
	self deny: (csv includesSubstring: '3.16')
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testScoreOfMatchesClassScorer [
	| reporter |
	reporter := self reporter.
	reporter scorer classScorers do: [ :each |
		self assert: (reporter scoreOf: each) equals: each score ]
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testSummary [
	| summary |
	summary := self reporter summary.
	self assert: (summary at: 'classCount') equals: 12.
	self assert: (summary at: 'zeroScoreRatio') equals: 0.25.
	self assert: (summary at: 'p50') equals: 9.0.
	self assert: (summary at: 'p90') equals: 12.0.
	self assert: (summary at: 'p95') equals: 21.0.
	self assert: (summary at: 'p99') equals: 21.0.
	self assert: (summary at: 'max') equals: 21.0.
	self assert: (summary at: 'minScoreCount') equals: 4.
	self assert: (summary at: 'excludedCount') equals: 1.
	self assert: (summary at: 'excludedByReason') size equals: 1.
	self assert: ((summary at: 'excludedByReason') at: 'trait') equals: 1
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testSummaryIgnoresWorstAndTopPercent [
	self assert: ((self reporter worst: 1) topPercent: 5) summary equals: self reporter summary.
	self assert: ((self reporter minScore: 9.5) summary at: 'minScoreCount') equals: 5.
	self assert: ((self reporter minScore: 0) summary at: 'minScoreCount') equals: 12
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testSummaryKeysInOrder [
	self
		assert: self reporter summary keys asArray
		equals: #( 'classCount' 'zeroScoreRatio' 'p50' 'p90' 'p95' 'p99' 'max' 'minScoreCount' 'excludedCount' 'excludedByReason' )
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testSummaryOfEmptyScope [
	| reporter summary |
	reporter := MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'NoSuchPackageForMeteorScopeTests*').
	summary := reporter summary.
	self assert: (summary at: 'classCount') equals: 0.
	self assert: (summary at: 'zeroScoreRatio') isNil.
	self assert: (summary at: 'p50') isNil.
	self assert: (summary at: 'max') isNil.
	self assert: (summary at: 'minScoreCount') equals: 0.
	self assert: (summary at: 'excludedCount') equals: 0.
	self assert: reporter classScorers isEmpty.
	self assert: reporter reportCsv lines size equals: 1.
	self assert: reporter reportCsv last equals: Character lf.
	self assert: ((STONJSON fromString: reporter reportJson) at: 'classes') isEmpty
]

{ #category : 'tests' }
MtMeteorScoreReporterTest >> testTopPercentOfEmptyScope [
	| reporter |
	reporter := (MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'NoSuchPackageForMeteorScopeTests*')) topPercent: 5.
	self assert: reporter classScorers isEmpty.
	self assert: reporter reportCsv lines size equals: 1.
	self assert: ((STONJSON fromString: reporter reportJson) at: 'classes') isEmpty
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
MtMeteorScoreReporterTest >> testWorst [
	| worst |
	self assert: (self namesOf: (self reporter worst: 2)) equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' )).
	worst := self reporter worst.
	self assert: worst worstCount equals: 20.
	self assert: (self namesOf: worst) size equals: 4.
	self assert: (self namesOf: ((self reporter minScore: 0) worst: 100)) size equals: 9
]
