"
I am one meteor score report: a snapshot that an MtMeteorScoreReporter builds from its scorer and filters. I hold one MtMeteorClassScoreRecord per class scorer of the scorer, copies of the rules in effect and the reporter (a copy) whose filters I apply. I do not change after I am built, even when the scorer's rules or exclusion policy change in place, so every format written from me agrees with every other.

Responsibility:
- List the class scorers (#classScorers): the non-excluded ones scoring above 0 and at least minScore (and at least P(100 - topPercent) of the whole population when topPercent is set; ties are all kept), ordered by score descending, then class name, then package name, at most worstCount of them when set; the rank is the 1-based position. The filters combine with AND in that fixed order
- List the excluded class scorers, sorted by class name then package name (#excludedClassScorers)
- Answer the facts of each class scorer as they were when I was built (#scoreOf:, #breakdownOf:, #isExtension:, #exclusionReasonsOf:)
- Summarize every class result that is not excluded, whatever the filters (#summary): classCount, zeroScoreRatio, p50, p90, p95, p99, max, minScoreCount (scores >= minScore), excludedCount and excludedByReason, with the raw (unrounded) values
- Answer the target packages, the filters and the rules in effect
- Answer a formatter of mine (#jsonFormatter, #csvFormatter), leaving rounding and the String-only conversion to it

Collaborators:
- MtMeteorScoreReporter: builds me (#buildReport) and holds the filters I apply
- MtMeteorClassScoreRecord: the result of one class scorer, and the orders I sort with
- MtMeteorScoreRule: I hold copies of the rules, so that reweighting a rule in place does not change me
- MtMeteorScoreFormatter: writes me as JSON (MtMeteorScoreJsonFormatter) or CSV (MtMeteorScoreCsvFormatter)

Public API and Key Messages:
- MtMeteorScoreReport class >> reporter: aReporter records: aCollectionOfRecords - a report of the records with the filters of aReporter (keep aReporter unchanged afterwards; MtMeteorScoreReporter >> #buildReport passes a copy)
- #classScorers - the listed MtMeteorClassScorers in rank order
- #excludedClassScorers - the excluded class scorers, sorted by class name then package name
- #scoreOf: aClassScorer, #breakdownOf: aClassScorer, #isExtension: aClassScorer, #exclusionReasonsOf: aClassScorer - the facts of a class scorer I hold (listed, unlisted or excluded); a class scorer I do not hold signals an Error. The breakdowns, reasons and rules I answer are copies, so changing them does not change me
- #packages - the target packages; #rules - copies of the rules; #minScore, #worstCount, #topPercent - the filters (nil when not set)
- #summary - an OrderedDictionary with String keys (raw values; nil when there is no class)
- #jsonFormatter, #csvFormatter - a new MtMeteorScoreJsonFormatter (full) / MtMeteorScoreCsvFormatter on me

Example:
  report := ((MtMeteorScope packageNameMatches: 'Soil*') reporter worst: 10) buildReport.
  report classScorers first subject.
  report scoreOf: report classScorers first.
  report summary.
  report jsonFormatter format.
  report jsonFormatter beSimple format.
  report csvFormatter writeTo: 'worst.csv'.

Percentile: the method of the survey script simulate.py, not the textbook nearest rank. Over the n scores sorted ascending, P(p) is the element at 0-based index floor(p * n / 100), clamped to n - 1 (so on 1..100, P50 is 51). simulate.py computes int(p / 100 * n) in floating point; I use exact arithmetic, which gives the same index for p = 50, 90, 95 and 99 and every n up to 200000, but does not reproduce Python's float artifacts for other p (e.g. int(0.29 * 100) = 28). Zero scores are part of the population. Filtering and statistics use the raw scores.

Internal Representation:
- reporter - the MtMeteorScoreReporter (a copy) whose filters I apply and whose scorer's collector gives the target packages
- rules - an Array of copies of the scorer's rules, in the scorer's order
- records - an IdentityDictionary MtMeteorClassScorer -> its MtMeteorClassScoreRecord, for every class scorer of the scorer
"
Class {
	#name : 'MtMeteorScoreReport',
	#superclass : 'Object',
	#instVars : [
		'reporter',
		'rules',
		'records'
	],
	#category : 'MeteorScope-Reporter',
	#package : 'MeteorScope-Reporter'
}

{ #category : 'instance creation' }
MtMeteorScoreReport class >> reporter: aReporter records: aCollectionOfRecords [
	^ self new
		  setReporter: aReporter records: aCollectionOfRecords;
		  yourself
]

{ #category : 'accessing' }
MtMeteorScoreReport >> breakdownOf: aClassScorer [
	"A copy, so that changing it does not change me (the entries themselves are immutable)."

	^ (self recordOf: aClassScorer) breakdown copy
]

{ #category : 'accessing' }
MtMeteorScoreReport >> classScorers [
	"The listed class scorers in rank order."

	| threshold selected |
	threshold := self listingThreshold.
	selected := self sorted: (self targetRecords select: [ :each | each score > 0 and: [ each score >= threshold ] ]).
	self worstCount ifNotNil: [ :count | selected := selected first: (count min: selected size) ].
	^ selected collect: [ :each | each classScorer ]
]

{ #category : 'accessing' }
MtMeteorScoreReport >> csvFormatter [
	^ MtMeteorScoreCsvFormatter on: self
]

{ #category : 'accessing' }
MtMeteorScoreReport >> excludedClassScorers [
	^ self excludedRecords collect: [ :each | each classScorer ]
]

{ #category : 'private' }
MtMeteorScoreReport >> excludedCountsByReason: aCollectionOfRecords [
	"Count every reason of every excluded record, so a class excluded for two reasons counts once for each."

	| counts |
	counts := OrderedDictionary new.
	aCollectionOfRecords do: [ :record |
		record exclusionReasons do: [ :reason |
			counts at: reason asString put: (counts at: reason asString ifAbsent: [ 0 ]) + 1 ] ].
	^ counts
]

{ #category : 'private' }
MtMeteorScoreReport >> excludedRecords [
	^ (records values select: [ :each | each isExcluded ]) asArray sort: [ :a :b | a namePrecedes: b ]
]

{ #category : 'accessing' }
MtMeteorScoreReport >> exclusionReasonsOf: aClassScorer [
	"A copy, so that changing it does not change me."

	^ (self recordOf: aClassScorer) exclusionReasons copy
]

{ #category : 'testing' }
MtMeteorScoreReport >> isExtension: aClassScorer [
	^ (self recordOf: aClassScorer) isExtension
]

{ #category : 'accessing' }
MtMeteorScoreReport >> jsonFormatter [
	"A full JSON formatter of me; send it #beSimple for the simple form."

	^ MtMeteorScoreJsonFormatter on: self
]

{ #category : 'private' }
MtMeteorScoreReport >> listingThreshold [
	"minScore, raised to P(100 - topPercent) of the whole population when topPercent is set."

	| percentile |
	self topPercent ifNil: [ ^ self minScore ].
	percentile := self percentile: 100 - self topPercent ofSorted: self sortedScores.
	^ percentile
		  ifNil: [ self minScore ]
		  ifNotNil: [ self minScore max: percentile ]
]

{ #category : 'accessing' }
MtMeteorScoreReport >> minScore [
	^ reporter minScore
]

{ #category : 'accessing' }
MtMeteorScoreReport >> packages [
	^ (reporter scorer collector packageResults collect: [ :each | each subject ]) asArray
]

{ #category : 'private' }
MtMeteorScoreReport >> percentile: aNumber ofSorted: anAscendingSequence [
	"simulate.py's method, not the textbook nearest rank: the element at 0-based index floor(p * n / 100), clamped to n - 1. Answer nil for an empty sequence."

	| n |
	(aNumber isNumber and: [ aNumber between: 0 and: 100 ]) ifFalse: [
		^ self error: 'percentile must be a number from 0 to 100' ].
	n := anAscendingSequence size.
	n = 0 ifTrue: [ ^ nil ].
	^ anAscendingSequence at: ((aNumber * n / 100) floor min: n - 1) + 1
]

{ #category : 'private' }
MtMeteorScoreReport >> recordOf: aClassScorer [
	^ records at: aClassScorer
]

{ #category : 'accessing' }
MtMeteorScoreReport >> rules [
	"Copies of the rules I was built with, so that reweighting one does not change me."

	^ rules collect: [ :each | each copy ]
]

{ #category : 'accessing' }
MtMeteorScoreReport >> scoreOf: aClassScorer [
	^ (self recordOf: aClassScorer) score
]

{ #category : 'private' }
MtMeteorScoreReport >> setReporter: aReporter records: aCollectionOfRecords [
	reporter := aReporter.
	rules := (aReporter scorer rules collect: [ :each | each copy ]) asArray.
	records := IdentityDictionary new.
	aCollectionOfRecords do: [ :each | records at: each classScorer put: each ]
]

{ #category : 'private' }
MtMeteorScoreReport >> sorted: aCollectionOfRecords [
	^ aCollectionOfRecords asArray sort: [ :a :b | a precedes: b ]
]

{ #category : 'private' }
MtMeteorScoreReport >> sortedScores [
	^ (self targetRecords collect: [ :each | each score ]) asArray sort
]

{ #category : 'accessing' }
MtMeteorScoreReport >> summary [
	"The distribution of the scores of every class result that is not excluded, whatever the filters (raw values); minScore is used only for minScoreCount."

	| scores excluded summary |
	scores := self sortedScores.
	excluded := self excludedRecords.
	(summary := OrderedDictionary new)
		at: 'classCount' put: scores size;
		at: 'zeroScoreRatio' put: (self zeroScoreRatioOf: scores).
	#( 50 90 95 99 ) do: [ :each | summary at: 'p' , each printString put: (self percentile: each ofSorted: scores) ].
	^ summary
		  at: 'max' put: (scores ifEmpty: [ nil ] ifNotEmpty: [ scores last ]);
		  at: 'minScoreCount' put: (scores count: [ :each | each >= self minScore ]);
		  at: 'excludedCount' put: excluded size;
		  at: 'excludedByReason' put: (self excludedCountsByReason: excluded);
		  yourself
]

{ #category : 'private' }
MtMeteorScoreReport >> targetRecords [
	"The population: every class result that is not excluded, extension parts and zero scores included."

	^ (records values reject: [ :each | each isExcluded ]) asArray
]

{ #category : 'accessing' }
MtMeteorScoreReport >> topPercent [
	^ reporter topPercent
]

{ #category : 'accessing' }
MtMeteorScoreReport >> worstCount [
	^ reporter worstCount
]

{ #category : 'private' }
MtMeteorScoreReport >> zeroScoreRatioOf: aCollectionOfScores [
	"The ratio of the zero scores as a Float, or nil when there is no score."

	aCollectionOfScores ifEmpty: [ ^ nil ].
	^ ((aCollectionOfScores count: [ :each | each = 0 ]) / aCollectionOfScores size) asFloat
]
