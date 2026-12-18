"
I verify MtMeteorScoreJsonFormatter: the OrderedDictionary it makes of an MtMeteorScoreReport (#dictionary: top-level keys, the simple form of #beSimple without rules and excluded, target and filters, rules, summary, class rows with their ranks and breakdowns, excluded classes, String keys and no Symbols, rounding to one decimal) and the JSON it writes (#format).

See MtMeteorScoreReportTestCase for the fixture package and its scores.
"
Class {
	#name : 'MtMeteorScoreJsonFormatterTest',
	#superclass : 'MtMeteorScoreReportTestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScoreJsonFormatterTest >> collectStringsIn: anObject into: aCollection [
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
MtMeteorScoreJsonFormatterTest >> dictionaryOf: aReporter [
	^ (MtMeteorScoreJsonFormatter on: aReporter buildReport) dictionary
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testBreakdownOmitsZeroPoints [
	| scorer alpha |
	scorer := self scorer.
	(self ruleNamed: #numberOfVariables of: scorer) weight: 0.
	alpha := ((self dictionaryOf: (MtMeteorScoreReporter on: scorer)) at: 'classes') first.
	self assert: (alpha at: 'class') equals: (self fixtureName: 'Alpha').
	self assert: (alpha at: 'breakdown') keys asArray equals: #( 'numberOfArguments' ).
	self assert: (alpha at: 'score') equals: 12.0
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testClassRow [
	| alpha |
	alpha := ((self dictionaryOf: self reporter) at: 'classes') first.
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
MtMeteorScoreJsonFormatterTest >> testExcluded [
	| excluded |
	excluded := (self dictionaryOf: self reporter) at: 'excluded'.
	self assert: excluded size equals: 1.
	self assert: (excluded first at: 'class') equals: (self fixtureName: 'Trait').
	self assert: (excluded first at: 'package') equals: 'MeteorScope-Tests-ReporterFixture'.
	self assert: (excluded first at: 'reasons') asArray equals: #( 'trait' ).
	self assert: (excluded first at: 'reasons') first isSymbol not
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testExtensionPartIsListed [
	| row |
	row := self classRowNamed: 'ExtensionTarget' in: (self dictionaryOf: (self reporter minScore: 0)).
	self assert: (row at: 'isExtension').
	self assert: (row at: 'package') equals: 'MeteorScope-Tests-ReporterFixture'.
	self assert: (row at: 'score') equals: 9.0
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testFormat [
	| report json parsed |
	report := self reporter buildReport.
	json := (MtMeteorScoreJsonFormatter on: report) format.
	self assert: json equals: (STONJSON toStringPretty: (MtMeteorScoreJsonFormatter on: report) dictionary).
	parsed := STONJSON fromString: json.
	self assert: (parsed at: 'classes') size equals: 4.
	self assert: ((parsed at: 'classes') first at: 'class') equals: (self fixtureName: 'Alpha').
	self assert: ((parsed at: 'classes') first at: 'score') equals: 21.0
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testFormatOfEmptyScope [
	| reporter |
	reporter := MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'NoSuchPackageForMeteorScopeTests*').
	self assert: ((STONJSON fromString: (MtMeteorScoreJsonFormatter on: reporter buildReport) format) at: 'classes') isEmpty.
	self assert: ((STONJSON fromString: (MtMeteorScoreJsonFormatter on: (reporter topPercent: 5) buildReport) format) at: 'classes') isEmpty
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testHoldsNoSymbols [
	| strings |
	strings := OrderedCollection new.
	self collectStringsIn: (self dictionaryOf: (self reporter minScore: 0)) into: strings.
	self assert: (strings anySatisfy: [ :each | each isString ]).
	self deny: (strings anySatisfy: [ :each | each isSymbol ])
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testMethodEntry [
	| arguments |
	arguments := ((self classRowNamed: 'Alpha' in: (self dictionaryOf: self reporter)) at: 'breakdown') at: 'numberOfArguments'.
	self
		assert: arguments keys asArray
		equals: #( 'unit' 'value' 'riskGrade' 'points' 'weight' 'worstSelector' 'worstSide' 'otherMiddleOrHighRiskMethodsCount' ).
	self
		assert: arguments values asArray
		equals: #( 'method' 14 'high' 12.0 1.0 'args14:b:c:d:e:f:g:h:i:j:k:l:m:n:' 'instance' 0 )
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testMethodEntryEvidence [
	| dictionary charlie echo |
	dictionary := self dictionaryOf: (self reporter minScore: 0).
	charlie := ((self classRowNamed: 'Charlie' in: dictionary) at: 'breakdown') at: 'numberOfArguments'.
	self assert: (charlie at: 'worstSide') equals: 'class'.
	echo := ((self classRowNamed: 'Echo' in: dictionary) at: 'breakdown') at: 'numberOfArguments'.
	self assert: (echo at: 'points') equals: 9.5.
	self assert: (echo at: 'otherMiddleOrHighRiskMethodsCount') equals: 1
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testRanksDoNotChangeWithWorst [
	| classes |
	classes := (self dictionaryOf: ((self reporter minScore: 0) worst: 3)) at: 'classes'.
	self assert: (classes collect: [ :each | each at: 'rank' ]) asArray equals: #( 1 2 3 ).
	self
		assert: (classes collect: [ :each | each at: 'class' ]) asArray
		equals: (self namesOfSuffixes: #( 'Alpha' 'Bravo' 'Charlie' ))
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testRanksStartAtOne [
	self
		assert: (((self dictionaryOf: (self reporter minScore: 0)) at: 'classes') collect: [ :each | each at: 'rank' ]) asArray
		equals: (1 to: 9) asArray.
	self
		assert: (((self dictionaryOf: self reporter) at: 'classes') collect: [ :each | each at: 'rank' ]) asArray
		equals: (1 to: 4) asArray
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testRoundsToOneDecimal [
	| scorer report dictionary row json |
	scorer := self scorer.
	(self ruleNamed: #numberOfArguments of: scorer) weight: 1 / 3.
	report := ((MtMeteorScoreReporter on: scorer) minScore: 0) buildReport.
	dictionary := (MtMeteorScoreJsonFormatter on: report) dictionary.
	row := self classRowNamed: 'Echo' in: dictionary.
	self assert: (row at: 'score') equals: 3.2.
	self assert: (((row at: 'breakdown') at: 'numberOfArguments') at: 'points') equals: 3.2.
	row := self classRowNamed: 'Bravo' in: dictionary.
	self assert: (row at: 'score') equals: 4.0.
	json := (MtMeteorScoreJsonFormatter on: report) format.
	self assert: (json includesSubstring: '3.2').
	self deny: (json includesSubstring: '3.16')
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testRules [
	| rules first |
	rules := (self dictionaryOf: self reporter) at: 'rules'.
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
MtMeteorScoreJsonFormatterTest >> testSimpleOmitsRulesAndExcluded [
	| formatter report full simple |
	report := self reporter buildReport.
	formatter := MtMeteorScoreJsonFormatter on: report.
	self assert: formatter report identicalTo: report.
	self assert: formatter isFull.
	self assert: formatter beSimple identicalTo: formatter.
	self deny: formatter isFull.
	simple := formatter dictionary.
	self assert: simple keys asArray equals: #( 'target' 'filters' 'summary' 'classes' ).
	full := (MtMeteorScoreJsonFormatter on: report) dictionary.
	simple keysAndValuesDo: [ :key :value | self assert: value equals: (full at: key) ].
	self assert: formatter format equals: (STONJSON toString: simple).
	self deny: (formatter format includes: Character lf)
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testSummary [
	| report summary |
	report := self reporter buildReport.
	summary := (MtMeteorScoreJsonFormatter on: report) dictionary at: 'summary'.
	self assert: summary keys asArray equals: report summary keys asArray.
	self assert: (summary at: 'p50') equals: 9.0.
	self assert: (summary at: 'p50') isFloat.
	self assert: (summary at: 'max') equals: 21.0.
	self assert: (summary at: 'classCount') equals: 12.
	self assert: ((summary at: 'excludedByReason') at: 'trait') equals: 1
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testSummaryRoundsPercentilesAndMax [
	| scorer report summary |
	scorer := self scorer.
	(self ruleNamed: #numberOfArguments of: scorer) weight: 1 / 3.
	report := (MtMeteorScoreReporter on: scorer) buildReport.
	self assert: (report summary at: 'p50') equals: 19 / 6.
	summary := (MtMeteorScoreJsonFormatter on: report) dictionary at: 'summary'.
	self assert: (summary at: 'p50') equals: 3.2.
	#( 'p50' 'p90' 'p95' 'p99' 'max' ) do: [ :each |
		self assert: (summary at: each) equals: ((report summary at: each) * 10) rounded / 10.0 ]
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testTargetAndFilters [
	| dictionary filters |
	dictionary := self dictionaryOf: self reporter.
	self assert: ((dictionary at: 'target') at: 'packages') asArray equals: #( 'MeteorScope-Tests-ReporterFixture' ).
	filters := dictionary at: 'filters'.
	self assert: filters keys asArray equals: #( 'minScore' 'worst' 'topPercent' ).
	self assert: (filters at: 'minScore') equals: 10.
	self assert: (filters at: 'worst') isNil.
	self assert: (filters at: 'topPercent') isNil.
	filters := (self dictionaryOf: ((self reporter worst: 2) topPercent: 5)) at: 'filters'.
	self assert: (filters at: 'worst') equals: 2.
	self assert: (filters at: 'topPercent') equals: 5
]

{ #category : 'tests' }
MtMeteorScoreJsonFormatterTest >> testTopLevelKeys [
	self
		assert: (self dictionaryOf: self reporter) keys asArray
		equals: #( 'target' 'filters' 'rules' 'summary' 'classes' 'excluded' )
]
