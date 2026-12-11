"
I report the meteor scores of an MtMeteorScorer: I sort its class scorers, filter them, rank them, summarize the score distribution and write the result as a Dictionary, JSON or CSV, so that users and coding agents can see which classes to refactor first.

Responsibility:
- Order the class scorers by score descending, then class name, then package name (#classScorers); the rank is the 1-based position in that order
- Filter them with #minScore: (always on, 10 by default; #minScore: 0 turns it off), #worst: / #worst (the first n, 20 by default) and #topPercent: (scores at or above P(100 - p) of the whole population; ties are all kept, so the list can be longer than p%). The filters combine with AND, are applied in that fixed order whatever order they were sent in, and each answers a new reporter (a copy). Classes scoring 0 are never listed
- Summarize every class result that is not excluded, whatever the filters (#summary): classCount, zeroScoreRatio, p50, p90, p95, p99, max, minScoreCount (scores >= minScore), excludedCount and excludedByReason
- Convert the report to an OrderedDictionary with String keys and no Symbols (#asDictionary), and write it as JSON (#reportJson, #reportJsonTo:) or CSV (#reportCsv, #reportCsvTo:); the files are written as UTF-8 to a temporary sibling file that then replaces an existing file, so a failed write leaves the old report in place; a directory is refused
- Compute each class scorer's breakdown and exclusion once per request (#classScorers, #excludedClassScorers, #summary, #asDictionary, #reportCsv and the messages built on them), and forget them when the request ends, so that a rule changed in place (e.g. with #weight:) shows in the next request

Collaborators:
- MtMeteorScorer: answers the class scorers (excluded ones included) and the rules
- MtMeteorClassScorer: the score, breakdown, package, extension flag and exclusion reasons of one class result
- MtMeteorScoreEntry: one breakdown item, converted with #asDictionary
- STONJSON: writes the JSON
- FileReference: the output file (#asFileReference accepts a path String too)

Public API and Key Messages:
- MtMeteorScoreReporter class >> on: aMeteorScorer - a reporter with the default filters (minScore 10, no worst, no topPercent)
- MtMeteorScoreReporter class >> percentile: aNumber ofSorted: anAscendingSequence - the percentile used by #summary and #topPercent: (0 <= aNumber <= 100, otherwise an Error)
- #minScore: aNumber, #worst: anInteger, #worst, #topPercent: aNumber - filtered copies; invalid arguments signal an Error
- #minScore, #worstCount, #topPercent, #scorer - the settings (#worstCount and #topPercent are nil when not set)
- #classScorers - the filtered and sorted MtMeteorClassScorers
- #excludedClassScorers - the excluded class scorers, sorted by class name then package name
- #scoreOf: aClassScorer, #breakdownOf: aClassScorer - computed from the current rules (once per request inside a request)
- #summary, #asDictionary - OrderedDictionaries with String keys
- #reportJson, #reportCsv - Strings; #reportJsonTo: aFileOrPath, #reportCsvTo: aFileOrPath - write them and answer the FileReference

Example:
  reporter := MtMeteorScoreReporter on: (MtMeteorScorer packageNameMatches: 'Seaside-*').
  (reporter worst: 20) reportJson.
  reporter worst reportJsonTo: 'worst.json'.
  (reporter topPercent: 5) reportCsv.
  (reporter minScore: 0) classScorers.
  reporter summary.

Percentile: the method of the survey script simulate.py, not the textbook nearest rank. Over the n scores sorted ascending, P(p) is the element at 0-based index floor(p * n / 100), clamped to n - 1 (so on 1..100, P50 is 51). simulate.py computes int(p / 100 * n) in floating point; I use exact arithmetic, which gives the same index for p = 50, 90, 95 and 99 and every n up to 200000, but does not reproduce Python's float artifacts for other p (e.g. int(0.29 * 100) = 28). Zero scores are part of the population.

JSON (#asDictionary): target (packages), filters (minScore, worst, topPercent), rules (name, unit, thresholds, weight), summary, classes (rank, class, package, isExtension, score, breakdown: rule name -> entry, only the entries with points > 0) and excluded (class, package, reasons). Scores, points, percentiles and max are rounded to one decimal; filtering and statistics use the raw scores.
CSV (#reportCsv): a header line, then one line per listed class: rank, class, package, isExtension, score, then the points of each rule of the scorer in the MtMeteorScorer defaultRules order (rules that are not default rules follow in the scorer's order), 0.0 when the rule did not penalize the class. Fields are separated by commas and quoted as in RFC 4180, lines end with LF, booleans are true / false and numbers have one decimal.

Internal Representation:
- scorer - the MtMeteorScorer whose class scorers I report
- minScore - the lowest score listed (a non-negative Number)
- worstCount - the maximum number of classes listed, or nil
- topPercent - the percentage of the top scores listed (0 < p <= 100), or nil
- breakdowns - during a request, an IdentityDictionary MtMeteorClassScorer -> its breakdown; nil outside a request, since a breakdown depends on rules that can change in place
- partition - during a request, an Array of the non-excluded and the excluded class scorers of the scorer (each in the scorer's order); nil outside a request
"
Class {
	#name : 'MtMeteorScoreReporter',
	#superclass : 'Object',
	#instVars : [
		'scorer',
		'minScore',
		'worstCount',
		'topPercent',
		'breakdowns',
		'partition'
	],
	#category : 'MeteorScope-Reporter',
	#package : 'MeteorScope-Reporter'
}

{ #category : 'constants' }
MtMeteorScoreReporter class >> defaultMinScore [
	^ 10
]

{ #category : 'constants' }
MtMeteorScoreReporter class >> defaultWorstCount [
	^ 20
]

{ #category : 'instance creation' }
MtMeteorScoreReporter class >> on: aMeteorScorer [
	^ self new
		  setScorer: aMeteorScorer;
		  yourself
]

{ #category : 'actions' }
MtMeteorScoreReporter class >> percentile: aNumber ofSorted: anAscendingSequence [
	"simulate.py's method, not the textbook nearest rank: the element at 0-based index floor(p * n / 100), clamped to n - 1. Answer nil for an empty sequence."

	| n |
	(aNumber isNumber and: [ aNumber between: 0 and: 100 ]) ifFalse: [
		^ self error: 'percentile must be a number from 0 to 100' ].
	n := anAscendingSequence size.
	n = 0 ifTrue: [ ^ nil ].
	^ anAscendingSequence at: ((aNumber * n / 100) floor min: n - 1) + 1
]

{ #category : 'converting' }
MtMeteorScoreReporter >> asDictionary [
	^ self inRequest: [
		  OrderedDictionary new
			  at: 'target' put: self targetDictionary;
			  at: 'filters' put: self filtersDictionary;
			  at: 'rules' put: (self scorer rules collect: [ :each | self ruleDictionary: each ]) asArray;
			  at: 'summary' put: self summary;
			  at: 'classes' put: self classesArray;
			  at: 'excluded' put: (self excludedClassScorers collect: [ :each | self excludedDictionary: each ]) asArray;
			  yourself ]
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> breakdownOf: aClassScorer [
	^ breakdowns
		  ifNil: [ aClassScorer breakdown ]
		  ifNotNil: [ :cache | cache at: aClassScorer ifAbsentPut: [ aClassScorer breakdown ] ]
]

{ #category : 'private' }
MtMeteorScoreReporter >> classDictionary: aClassScorer rank: anInteger [
	| breakdown plainBreakdown |
	breakdown := self breakdownOf: aClassScorer.
	plainBreakdown := OrderedDictionary new.
	self scorer rules do: [ :rule |
		breakdown at: rule name ifPresent: [ :entry |
			entry points > 0 ifTrue: [ plainBreakdown at: rule name asString put: (self plainEntryDictionary: entry) ] ] ].
	^ OrderedDictionary new
		  at: 'rank' put: anInteger;
		  at: 'class' put: aClassScorer subject name asString;
		  at: 'package' put: aClassScorer package name asString;
		  at: 'isExtension' put: aClassScorer isExtension;
		  at: 'score' put: (self round: (self scoreOf: aClassScorer));
		  at: 'breakdown' put: plainBreakdown;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreReporter >> classScorer: aClassScorer precedes: anotherClassScorer [
	| score anotherScore name anotherName |
	score := self scoreOf: aClassScorer.
	anotherScore := self scoreOf: anotherClassScorer.
	score = anotherScore ifFalse: [ ^ score > anotherScore ].
	name := aClassScorer subject name.
	anotherName := anotherClassScorer subject name.
	name = anotherName ifFalse: [ ^ name < anotherName ].
	^ aClassScorer package name < anotherClassScorer package name
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> classScorers [
	"Answer the listed class scorers, sorted: the non-excluded ones scoring above 0 and at least minScore (and at least P(100 - topPercent) when set), at most worstCount of them when set."

	^ self inRequest: [
		  | threshold selected |
		  threshold := self minScore.
		  topPercent ifNotNil: [
			  (self class percentile: 100 - topPercent ofSorted: self sortedScores) ifNotNil: [ :percentile |
				  threshold := threshold max: percentile ] ].
		  selected := self sorted: (self targetClassScorers select: [ :each |
				               | score |
				               score := self scoreOf: each.
				               score > 0 and: [ score >= threshold ] ]).
		  worstCount ifNotNil: [ selected := selected first: (worstCount min: selected size) ].
		  selected ]
]

{ #category : 'private' }
MtMeteorScoreReporter >> classesArray [
	^ self classScorers withIndexCollect: [ :each :index | self classDictionary: each rank: index ]
]

{ #category : 'private' }
MtMeteorScoreReporter >> copyApplying: aBlock [
	^ self copy
		  in: aBlock;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreReporter >> csvField: aString [
	"RFC 4180: quote a field holding a comma, a double quote, CR or LF, doubling the double quotes inside."

	(aString anySatisfy: [ :each | ',"' , String cr , String lf includes: each ]) ifFalse: [ ^ aString ].
	^ String streamContents: [ :stream |
		  stream nextPut: $".
		  aString do: [ :each |
			  each = $" ifTrue: [ stream nextPut: $" ].
			  stream nextPut: each ].
		  stream nextPut: $" ]
]

{ #category : 'private' }
MtMeteorScoreReporter >> csvNumber: aNumber [
	^ aNumber printShowingDecimalPlaces: 1
]

{ #category : 'private' }
MtMeteorScoreReporter >> csvRowOf: aClassScorer rank: anInteger [
	| breakdown |
	breakdown := self breakdownOf: aClassScorer.
	^ {
		  anInteger printString.
		  aClassScorer subject name asString.
		  aClassScorer package name asString.
		  aClassScorer isExtension printString.
		  self csvNumber: (self round: (self scoreOf: aClassScorer)) } , (self csvRules collect: [ :rule |
		   self csvNumber: (self round: (breakdown at: rule name ifPresent: [ :entry | entry points ] ifAbsent: [ 0 ])) ])
]

{ #category : 'private' }
MtMeteorScoreReporter >> csvRules [
	"The scorer's rules in the MtMeteorScorer defaultRules order; rules that are not default rules follow in the scorer's order."

	| defaultNames rules |
	defaultNames := MtMeteorScorer defaultRules collect: [ :each | each name ].
	rules := self scorer rules asArray.
	^ (defaultNames flatCollect: [ :name | rules select: [ :each | each name = name ] ])
	  , (rules reject: [ :each | defaultNames includes: each name ])
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> excludedClassScorers [
	^ self inRequest: [
		  self partition second sorted: [ :a :b |
			  a subject name = b subject name
				  ifTrue: [ a package name < b package name ]
				  ifFalse: [ a subject name < b subject name ] ] ]
]

{ #category : 'private' }
MtMeteorScoreReporter >> excludedCountsByReason: aCollectionOfClassScorers [
	"Count every reason of every excluded class scorer, so a class excluded for two reasons counts once for each."

	| counts |
	counts := OrderedDictionary new.
	aCollectionOfClassScorers do: [ :each |
		each exclusionReasons do: [ :reason |
			counts at: reason asString put: (counts at: reason asString ifAbsent: [ 0 ]) + 1 ] ].
	^ counts
]

{ #category : 'private' }
MtMeteorScoreReporter >> excludedDictionary: aClassScorer [
	^ OrderedDictionary new
		  at: 'class' put: aClassScorer subject name asString;
		  at: 'package' put: aClassScorer package name asString;
		  at: 'reasons' put: (aClassScorer exclusionReasons collect: [ :each | each asString ]) asArray;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreReporter >> filtersDictionary [
	^ OrderedDictionary new
		  at: 'minScore' put: self minScore;
		  at: 'worst' put: self worstCount;
		  at: 'topPercent' put: self topPercent;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreReporter >> inRequest: aBlock [
	"Evaluate aBlock caching the breakdowns and the exclusions, unless already inside a request; forget them afterwards, so that the next request sees the current rules."

	breakdowns ifNotNil: [ ^ aBlock value ].
	breakdowns := IdentityDictionary new.
	^ aBlock ensure: [
		  breakdowns := nil.
		  partition := nil ]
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

{ #category : 'private' }
MtMeteorScoreReporter >> partition [
	"Answer an Array of the non-excluded and the excluded class scorers, asking each class scorer once per request."

	| compute |
	compute := [
	           | groups |
	           groups := self scorer classScorers asArray groupedBy: [ :each | each isExcludedFromScore ].
	           Array
		           with: (groups at: false ifAbsent: [ #(  ) ]) asArray
		           with: (groups at: true ifAbsent: [ #(  ) ]) asArray ].
	breakdowns ifNil: [ ^ compute value ].
	^ partition ifNil: [ partition := compute value ]
]

{ #category : 'private' }
MtMeteorScoreReporter >> plainEntryDictionary: anEntry [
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
MtMeteorScoreReporter >> plainValue: anObject [
	^ anObject isSymbol
		  ifTrue: [ anObject asString ]
		  ifFalse: [ anObject ]
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportCsv [
	^ self inRequest: [
		  String streamContents: [ :stream |
			  | lines |
			  lines := OrderedCollection with: #( 'rank' 'class' 'package' 'isExtension' 'score' ) , (self csvRules collect: [ :each | each name asString ]).
			  self classScorers doWithIndex: [ :each :index | lines add: (self csvRowOf: each rank: index) ].
			  lines do: [ :fields |
				  fields
					  do: [ :each | stream nextPutAll: (self csvField: each) ]
					  separatedBy: [ stream nextPut: $, ].
				  stream nextPut: Character lf ] ] ]
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportCsvTo: aFileOrPath [
	^ self write: self reportCsv to: aFileOrPath
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportJson [
	^ STONJSON toStringPretty: self asDictionary
]

{ #category : 'actions' }
MtMeteorScoreReporter >> reportJsonTo: aFileOrPath [
	^ self write: self reportJson to: aFileOrPath
]

{ #category : 'private' }
MtMeteorScoreReporter >> round: aNumber [
	"Round to one decimal without the Float artifacts of roundTo: 0.1 (e.g. 0.30000000000000004)."

	aNumber ifNil: [ ^ nil ].
	^ (aNumber * 10) rounded / 10.0
]

{ #category : 'private' }
MtMeteorScoreReporter >> ruleDictionary: aRule [
	^ OrderedDictionary new
		  at: 'name' put: aRule name asString;
		  at: 'unit' put: aRule unit asString;
		  at: 'thresholds' put: (Array withAll: aRule thresholds);
		  at: 'weight' put: aRule weight;
		  yourself
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> scoreOf: aClassScorer [
	"The same as aClassScorer score, without recomputing its breakdown."

	^ (self breakdownOf: aClassScorer) values inject: 0 into: [ :sum :each | sum + each points ]
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> scorer [
	^ scorer
]

{ #category : 'private' }
MtMeteorScoreReporter >> setMinScore: aNumber [
	minScore := aNumber
]

{ #category : 'initialization' }
MtMeteorScoreReporter >> setScorer: aMeteorScorer [
	scorer := aMeteorScorer.
	minScore := self class defaultMinScore
]

{ #category : 'private' }
MtMeteorScoreReporter >> setTopPercent: aNumber [
	topPercent := aNumber
]

{ #category : 'private' }
MtMeteorScoreReporter >> setWorstCount: anInteger [
	worstCount := anInteger
]

{ #category : 'private' }
MtMeteorScoreReporter >> sorted: aCollectionOfClassScorers [
	^ aCollectionOfClassScorers asArray sorted: [ :a :b | self classScorer: a precedes: b ]
]

{ #category : 'private' }
MtMeteorScoreReporter >> sortedScores [
	^ (self targetClassScorers collect: [ :each | self scoreOf: each ]) asArray sort
]

{ #category : 'accessing' }
MtMeteorScoreReporter >> summary [
	"The distribution of the scores of every class result that is not excluded, whatever the filters; minScore is used only for minScoreCount."

	^ self inRequest: [
		  | scores excluded summary |
		  scores := self sortedScores.
		  excluded := self excludedClassScorers.
		  (summary := OrderedDictionary new)
			  at: 'classCount' put: scores size;
			  at: 'zeroScoreRatio' put: (self zeroScoreRatioOf: scores).
		  #( 50 90 95 99 ) do: [ :each |
			  summary at: 'p' , each printString put: (self round: (self class percentile: each ofSorted: scores)) ].
		  summary
			  at: 'max' put: (self round: (scores ifNotEmpty: [ scores last ] ifEmpty: [ nil ]));
			  at: 'minScoreCount' put: (scores count: [ :each | each >= self minScore ]);
			  at: 'excludedCount' put: excluded size;
			  at: 'excludedByReason' put: (self excludedCountsByReason: excluded);
			  yourself ]
]

{ #category : 'private' }
MtMeteorScoreReporter >> targetClassScorers [
	"The population: every class result that is not excluded, extension parts and zero scores included."

	^ self partition first
]

{ #category : 'private' }
MtMeteorScoreReporter >> targetDictionary [
	^ OrderedDictionary new
		  at: 'packages' put: (self scorer collector packageResults collect: [ :each | each subject name asString ]) asArray;
		  yourself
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

{ #category : 'private' }
MtMeteorScoreReporter >> write: aString to: aFileOrPath [
	"Write aString as UTF-8 to a temporary sibling file, then let it replace an existing file, so that a failed write leaves the old file in place. Refuse a directory. Answer the FileReference."

	| file temporary |
	file := aFileOrPath asFileReference.
	file isDirectory ifTrue: [ ^ self error: 'cannot write the report to a directory: ' , file fullName ].
	temporary := file parent / (file basename , '.tmp').
	temporary ensureDelete.
	[ temporary writeStreamDo: [ :stream | stream nextPutAll: aString ] ] ifCurtailed: [ temporary ensureDelete ].
	file ensureDelete.
	temporary moveTo: file.
	^ file
]

{ #category : 'private' }
MtMeteorScoreReporter >> zeroScoreRatioOf: aCollectionOfScores [
	"The ratio of the zero scores as a Float, or nil when there is no score."

	aCollectionOfScores ifEmpty: [ ^ nil ].
	^ ((aCollectionOfScores count: [ :each | each = 0 ]) / aCollectionOfScores size) asFloat
]
