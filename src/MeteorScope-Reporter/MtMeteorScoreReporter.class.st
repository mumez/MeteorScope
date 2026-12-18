"
I build the meteor score reports of an MtMeteorScorer: I hold the filters, and each #buildReport records every class scorer once into a new MtMeteorScoreReport, which ranks, filters and summarizes them and which the formatters write as JSON or CSV, so that users and coding agents can see which classes to refactor first.

Responsibility:
- Hold the filters: #minScore: (always on, 10 by default; #minScore: 0 turns it off), #worst: / #worst (the first n, 20 by default) and #topPercent: (scores at or above P(100 - p) of the whole population). Each answers a new reporter (a copy); the report applies them with AND in a fixed order whatever order they were sent in (see MtMeteorScoreReport)
- Build a new report on each #buildReport (and so on each #report... message), so that a rule changed in place (e.g. with #weight:) shows in the next report; a report itself never changes
- Write a new report as JSON (#reportJson, #reportJsonTo:), simple, compact JSON without the rules and the excluded classes (#reportSimpleJson, #reportSimpleJsonTo:) or CSV (#reportCsv, #reportCsvTo:) through the formatter of a new report (MtMeteorScoreReport >> #jsonFormatter, #csvFormatter)

Collaborators:
- MtMeteorScorer: answers the class scorers (excluded ones included) and the rules
- MtMeteorClassScoreRecord: records the result of one class scorer
- MtMeteorScoreReport: the snapshot I build; it lists, ranks and summarizes the records
- MtMeteorScoreJsonFormatter, MtMeteorScoreCsvFormatter: write a report (obtained from the report)

Public API and Key Messages:
- MtMeteorScoreReporter class >> on: aMeteorScorer - a reporter with the default filters (minScore 10, no worst, no topPercent)
- #minScore: aNumber, #worst: anInteger, #worst, #topPercent: aNumber - filtered copies; invalid arguments signal an Error
- #minScore, #worstCount, #topPercent, #scorer - the settings; #scorer: sets the scorer (#worstCount and #topPercent are nil when not set)
- #buildReport - a new MtMeteorScoreReport, computed on each send (#classScorers, #excludedClassScorers, #scoreOf:, #breakdownOf:, #summary, ...)
- #reportJson, #reportSimpleJson, #reportCsv - Strings; #reportJsonTo: aFileOrPath, #reportSimpleJsonTo: aFileOrPath, #reportCsvTo: aFileOrPath - write them and answer the FileReference

Example:
  reporter := MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'Seaside-*').
  (reporter worst: 20) reportJson.
  reporter worst reportJsonTo: 'worst.json'.
  (reporter worst: 20) reportSimpleJson.
  (reporter topPercent: 5) reportCsv.
  (reporter minScore: 0) buildReport classScorers.
  reporter buildReport summary.
  report := reporter buildReport.
  report csvFormatter format.
  report jsonFormatter beSimple format.

Internal Representation:
- scorer - the MtMeteorScorer whose class scorers I report
- minScore - the lowest score listed (a non-negative Number)
- worstCount - the maximum number of classes listed, or nil
- topPercent - the percentage of the top scores listed (0 < p <= 100), or nil
"
Class {
	#name : 'MtMeteorScoreReporter',
	#superclass : 'Object',
	#instVars : [
		'scorer',
		'minScore',
		'worstCount',
		'topPercent'
	],
	#category : 'MeteorScope-Reporter',
	#package : 'MeteorScope-Reporter'
}

{ #category : 'defaults' }
MtMeteorScoreReporter class >> defaultMinScore [
	^ 10
]

{ #category : 'defaults' }
MtMeteorScoreReporter class >> defaultWorstCount [
	^ 20
]

{ #category : 'instance creation' }
MtMeteorScoreReporter class >> on: aMeteorScorer [
	^ self new
		  scorer: aMeteorScorer;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreReporter >> copyApplying: aBlock [
	^ self copy
		  in: aBlock;
		  yourself
]

{ #category : 'initialization' }
MtMeteorScoreReporter >> initialize [
	super initialize.
	minScore := self class defaultMinScore
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> minScore [
	^ minScore
]

{ #category : 'actions' }
MtMeteorScoreReporter >> minScore: aNumber [
	(aNumber isNumber and: [ aNumber >= 0 ]) ifFalse: [
		^ self error: 'minScore must be a non-negative number' ].
	^ self copyApplying: [ :copy | copy setMinScore: aNumber ]
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> scorer [
	^ scorer
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> scorer: aMeteorScorer [
	scorer := aMeteorScorer
]

{ #category : 'private' }
MtMeteorScoreReporter >> setMinScore: aNumber [
	minScore := aNumber
]


{ #category : 'private' }
MtMeteorScoreReporter >> setTopPercent: aNumber [
	topPercent := aNumber
]

{ #category : 'private' }
MtMeteorScoreReporter >> setWorstCount: anInteger [
	worstCount := anInteger
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> topPercent [
	^ topPercent
]

{ #category : 'actions' }
MtMeteorScoreReporter >> topPercent: aNumber [
	(aNumber isNumber and: [ aNumber > 0 and: [ aNumber <= 100 ] ]) ifFalse: [
		^ self error: 'topPercent must be a number greater than 0 and at most 100' ].
	^ self copyApplying: [ :copy | copy setTopPercent: aNumber ]
]

{ #category : 'actions' }
MtMeteorScoreReporter >> worst [
	^ self worst: self class defaultWorstCount
]

{ #category : 'actions' }
MtMeteorScoreReporter >> worst: anInteger [
	(anInteger isInteger and: [ anInteger > 0 ]) ifFalse: [
		^ self error: 'worst must be a positive integer' ].
	^ self copyApplying: [ :copy | copy setWorstCount: anInteger ]
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> worstCount [
	^ worstCount
]

{ #category : 'actions' }
MtMeteorScoreReporter >> buildReport [
	"Record every class scorer of the scorer once with the current rules and answer a new MtMeteorScoreReport with my filters."

	^ MtMeteorScoreReport
		  reporter: self copy
		  records: (self scorer classScorers collect: [ :each | MtMeteorClassScoreRecord of: each ])
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportCsv [
	^ self buildReport csvFormatter format
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportCsvTo: aFileOrPath [
	^ self buildReport csvFormatter writeTo: aFileOrPath
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportJson [
	^ self buildReport jsonFormatter format
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportJsonTo: aFileOrPath [
	^ self buildReport jsonFormatter writeTo: aFileOrPath
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportSimpleJson [
	"Compact JSON without the rules and the excluded classes, for coding agents."

	^ self buildReport jsonFormatter beSimple format
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportSimpleJsonTo: aFileOrPath [
	^ self buildReport jsonFormatter beSimple writeTo: aFileOrPath
]
