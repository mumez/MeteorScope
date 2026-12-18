"
I write one MtMeteorScoreReport as CSV: a header line, then one line per listed class with its rank, class, package, extension flag, score and the points of each rule.

Responsibility:
- Order the rule columns as MtMeteorScorer defaultRules; rules that are not default rules follow in the report's order (#columnRules)
- Write each listed class as one line: rank, class, package, isExtension, score, then the points of each rule, 0.0 when the rule did not penalize the class
- Quote fields as in RFC 4180 (#field:), end lines with LF, write booleans as true / false and numbers with one decimal

Collaborators:
- MtMeteorScoreReport: the report I write
- MtMeteorScorer: its defaultRules give the column order

Public API and Key Messages:
- MtMeteorScoreCsvFormatter class >> on: aReport - a formatter of aReport
- #format - the CSV String; #writeTo: aFileOrPath - write it (see MtMeteorScoreFormatter)

Example:
  report := ((MtMeteorScope packageNameMatches: 'Soil*') reporter topPercent: 5) buildReport.
  (MtMeteorScoreCsvFormatter on: report) format.

Internal Representation:
- (none beyond MtMeteorScoreFormatter's report)
"
Class {
	#name : 'MtMeteorScoreCsvFormatter',
	#superclass : 'MtMeteorScoreFormatter',
	#category : 'MeteorScope-Reporter',
	#package : 'MeteorScope-Reporter'
}

{ #category : 'private' }
MtMeteorScoreCsvFormatter >> columnRules [
	"The report's rules in the MtMeteorScorer defaultRules order; rules that are not default rules follow in the report's order."

	| defaultNames rules |
	defaultNames := MtMeteorScorer defaultRules collect: [ :each | each name ].
	rules := self report rules asArray.
	^ (defaultNames flatCollect: [ :name | rules select: [ :each | each name = name ] ])
	  , (rules reject: [ :each | defaultNames includes: each name ])
]

{ #category : 'private' }
MtMeteorScoreCsvFormatter >> field: aString [
	"RFC 4180: quote a field holding a comma, a double quote, CR or LF, doubling the double quotes inside."

	(aString anySatisfy: [ :each | ',"' , String cr , String lf includes: each ]) ifFalse: [ ^ aString ].
	^ String streamContents: [ :stream |
		  stream nextPut: $".
		  aString do: [ :each |
			  each = $" ifTrue: [ stream nextPut: $" ].
			  stream nextPut: each ].
		  stream nextPut: $" ]
]

{ #category : 'actions' }
MtMeteorScoreCsvFormatter >> format [
	| columnRules lines |
	columnRules := self columnRules.
	lines := OrderedCollection with: #( 'rank' 'class' 'package' 'isExtension' 'score' ) , (columnRules collect: [ :each | each name asString ]).
	self report classScorers doWithIndex: [ :each :index |
		lines add: (self rowOf: each rank: index rules: columnRules) ].
	^ String streamContents: [ :stream |
		  lines do: [ :fields |
			  fields
				  do: [ :each | stream nextPutAll: (self field: each) ]
				  separatedBy: [ stream nextPut: $, ].
			  stream nextPut: Character lf ] ]
]

{ #category : 'private' }
MtMeteorScoreCsvFormatter >> number: aNumber [
	^ (self round: aNumber) printShowingDecimalPlaces: 1
]

{ #category : 'private' }
MtMeteorScoreCsvFormatter >> rowOf: aClassScorer rank: anInteger rules: columnRules [
	| breakdown |
	breakdown := self report breakdownOf: aClassScorer.
	^ {
		  anInteger printString.
		  aClassScorer subject name asString.
		  aClassScorer package name asString.
		  (self report isExtension: aClassScorer) printString.
		  self number: (self report scoreOf: aClassScorer) } , (columnRules collect: [ :rule |
		   self number: (breakdown at: rule name ifPresent: [ :entry | entry points ] ifAbsent: [ 0 ]) ])
]
