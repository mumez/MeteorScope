"
I write one MtMeteorScoreReport as JSON. I first convert it to OrderedDictionaries with String keys and no Symbols (#dictionary), which coding agents can also read directly in the image, then write that with STONJSON. I am full by default; #beSimple leaves out the rules and the excluded classes, which a coding agent rarely needs (the summary already counts the excluded classes by reason), and writes compact JSON.

Responsibility:
- Convert the report to an OrderedDictionary (#dictionary): target (packages), filters (minScore, worst, topPercent), rules (name, unit, thresholds, weight; only when full), summary, classes (rank, class, package, isExtension, score, breakdown: rule name -> entry, only the entries with points > 0) and excluded (class, package, reasons; only when full)
- Round scores, points, percentiles and max to one decimal; turn Symbols into Strings
- Write the dictionary as JSON (#format): pretty-printed when full, compact when simple

Collaborators:
- MtMeteorScoreReport: the report I convert
- MtMeteorScoreEntry: one breakdown item, converted with #asDictionary
- STONJSON: writes the JSON

Public API and Key Messages:
- MtMeteorScoreJsonFormatter class >> on: aReport - a full formatter of aReport
- #beSimple - leave out rules and excluded and write compact JSON (answers me); #isFull - false after #beSimple, true by default
- #dictionary - the OrderedDictionary described above
- #format - the JSON String; #writeTo: aFileOrPath - write it (see MtMeteorScoreFormatter)

Example:
  report := ((MtMeteorScope packageNameMatches: 'Soil*') reporter worst: 20) buildReport.
  (MtMeteorScoreJsonFormatter on: report) dictionary.
  (MtMeteorScoreJsonFormatter on: report) format.
  (MtMeteorScoreJsonFormatter on: report) beSimple format.

Internal Representation:
- isFull - true to include rules and excluded (the default), false after #beSimple
"
Class {
	#name : 'MtMeteorScoreJsonFormatter',
	#superclass : 'MtMeteorScoreFormatter',
	#instVars : [
		'isFull'
	],
	#category : 'MeteorScope-Reporter',
	#package : 'MeteorScope-Reporter'
}

{ #category : 'actions' }
MtMeteorScoreJsonFormatter >> beSimple [
	"Leave out the rules and the excluded classes."

	isFull := false
]

{ #category : 'private' }
MtMeteorScoreJsonFormatter >> classDictionary: aClassScorer rank: anInteger [
	| breakdown plainBreakdown |
	breakdown := self report breakdownOf: aClassScorer.
	plainBreakdown := OrderedDictionary new.
	self report rules do: [ :rule |
		breakdown at: rule name ifPresent: [ :entry |
			entry points > 0 ifTrue: [ plainBreakdown at: rule name asString put: (self entryDictionary: entry) ] ] ].
	^ OrderedDictionary new
		  at: 'rank' put: anInteger;
		  at: 'class' put: aClassScorer subject name asString;
		  at: 'package' put: aClassScorer package name asString;
		  at: 'isExtension' put: (self report isExtension: aClassScorer);
		  at: 'score' put: (self round: (self report scoreOf: aClassScorer));
		  at: 'breakdown' put: plainBreakdown;
		  yourself
]

{ #category : 'converting' }
MtMeteorScoreJsonFormatter >> dictionary [
	"Answer the keys target, filters, rules (when full), summary, classes and excluded (when full), in that order."

	| dictionary |
	dictionary := OrderedDictionary new.
	dictionary
		at: 'target' put: self targetDictionary;
		at: 'filters' put: self filtersDictionary.
	self isFull ifTrue: [ dictionary at: 'rules' put: (self report rules collect: [ :each | self ruleDictionary: each ]) asArray ].
	dictionary
		at: 'summary' put: self summaryDictionary;
		at: 'classes' put: (self report classScorers withIndexCollect: [ :each :index | self classDictionary: each rank: index ]) asArray.
	self isFull ifTrue: [
		dictionary at: 'excluded' put: (self report excludedClassScorers collect: [ :each | self excludedDictionary: each ]) asArray ].
	^ dictionary
]

{ #category : 'private' }
MtMeteorScoreJsonFormatter >> entryDictionary: anEntry [
	"Answer anEntry's #asDictionary with String keys in a fixed order, Symbol values as Strings and the points rounded."

	| source keys plain |
	source := anEntry asDictionary.
	keys := #( #unit #value #riskGrade #points #weight #worstSelector #worstSide #otherMiddleOrHighRiskMethodsCount ) select: [ :each |
		        source includesKey: each ].
	keys := keys , ((source keys reject: [ :each | keys includes: each ]) asArray sorted: [ :a :b | a asString <= b asString ]).
	plain := OrderedDictionary new.
	keys do: [ :key |
		| value |
		value := source at: key.
		plain at: key asString put: (key = #points
				 ifTrue: [ self round: value ]
				 ifFalse: [ self plainValue: value ]) ].
	^ plain
]

{ #category : 'private' }
MtMeteorScoreJsonFormatter >> excludedDictionary: aClassScorer [
	^ OrderedDictionary new
		  at: 'class' put: aClassScorer subject name asString;
		  at: 'package' put: aClassScorer package name asString;
		  at: 'reasons' put: ((self report exclusionReasonsOf: aClassScorer) collect: [ :each | each asString ]) asArray;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreJsonFormatter >> filtersDictionary [
	^ OrderedDictionary new
		  at: 'minScore' put: self report minScore;
		  at: 'worst' put: self report worstCount;
		  at: 'topPercent' put: self report topPercent;
		  yourself
]

{ #category : 'actions' }
MtMeteorScoreJsonFormatter >> format [
	"Pretty-printed when full; compact (no indentation or line breaks) when simple, to keep it small for coding agents."

	^ self isFull
		  ifTrue: [ STONJSON toStringPretty: self dictionary ]
		  ifFalse: [ STONJSON toString: self dictionary ]
]

{ #category : 'initialization' }
MtMeteorScoreJsonFormatter >> initialize [
	super initialize.
	isFull := true
]

{ #category : 'testing' }
MtMeteorScoreJsonFormatter >> isFull [
	^ isFull
]

{ #category : 'private' }
MtMeteorScoreJsonFormatter >> plainValue: anObject [
	^ anObject isSymbol
		  ifTrue: [ anObject asString ]
		  ifFalse: [ anObject ]
]

{ #category : 'private' }
MtMeteorScoreJsonFormatter >> ruleDictionary: aRule [
	^ OrderedDictionary new
		  at: 'name' put: aRule name asString;
		  at: 'unit' put: aRule unit asString;
		  at: 'thresholds' put: (Array withAll: aRule thresholds);
		  at: 'weight' put: aRule weight;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreJsonFormatter >> summaryDictionary [
	"The report's summary with the percentiles and max rounded."

	| summary |
	summary := OrderedDictionary new.
	self report summary keysAndValuesDo: [ :key :value |
		summary at: key put: ((#( 'p50' 'p90' 'p95' 'p99' 'max' ) includes: key)
				 ifTrue: [ self round: value ]
				 ifFalse: [ value copy ]) ].
	^ summary
]

{ #category : 'private' }
MtMeteorScoreJsonFormatter >> targetDictionary [
	^ OrderedDictionary new
		  at: 'packages' put: (self report packages collect: [ :each | each name asString ]) asArray;
		  yourself
]
