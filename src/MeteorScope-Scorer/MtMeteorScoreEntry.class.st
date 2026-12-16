"
I am the abstract score of one meteor score item for a class: the value that was graded, its risk grade, the weighted points it earns and the weight used. My subclasses add the evidence specific to their unit. I am immutable: I am built complete from a rule and expose readers only.

Responsibility:
- Hold the graded value, risk grade, weighted points and weight of one item (#value, #riskGrade, #points, #weight)
- Tell my unit (#unit, #class or #method) and the item I score (#ruleName)
- Convert myself to a plain Dictionary of Symbols and Numbers for STON or JSON (#asDictionary)

Collaborators:
- MtMeteorScoreRule: grades the value and computes the points I hold
- MtMeteorClassScorer: creates my subclasses and keeps them in its #breakdown
- MtMeteorClassScoreEntry, MtMeteorMethodScoreEntry: my concrete subclasses

Public API and Key Messages:
- #ruleName, #unit, #value, #riskGrade, #points, #weight
- #isClassEntry, #isMethodEntry
- #asDictionary - {#unit -> ... . #value -> ... . #riskGrade -> ... . #points -> ... . #weight -> ...} plus my subclass's evidence

Example:
  entry := (MtMeteorScorer classScorerOf: PNGReadWriter) breakdown at: #linesOfCode.
  entry riskGrade.  ""#high""
  entry points.  ""18.0""
  entry asDictionary.

Internal Representation:
- ruleName - the name of the MtMeteorScoreRule I score (e.g. #linesOfCode)
- value - the graded Number
- riskGrade - #low, #middle or #high
- points - the weighted points, overflow (and for a method item, spread) included
- weight - the weight of the rule
"
Class {
	#name : 'MtMeteorScoreEntry',
	#superclass : 'Object',
	#instVars : [
		'ruleName',
		'value',
		'riskGrade',
		'points',
		'weight'
	],
	#category : 'MeteorScope-Scorer',
	#package : 'MeteorScope-Scorer'
}

{ #category : 'testing' }
MtMeteorScoreEntry class >> isAbstract [
	^ self == MtMeteorScoreEntry
]

{ #category : 'converting' }
MtMeteorScoreEntry >> asDictionary [
	^ Dictionary newFrom: self associations
]

{ #category : 'private' }
MtMeteorScoreEntry >> associations [
	^ {
		  (#unit -> self unit).
		  (#value -> self value).
		  (#riskGrade -> self riskGrade).
		  (#points -> self points).
		  (#weight -> self weight) }
]

{ #category : 'initialization' }
MtMeteorScoreEntry >> initRule: aRule value: aNumber points: aPointsNumber [
	ruleName := aRule name.
	value := aNumber.
	riskGrade := aRule riskGradeOf: aNumber.
	points := aPointsNumber.
	weight := aRule weight
]

{ #category : 'testing' }
MtMeteorScoreEntry >> isClassEntry [
	^ self unit = #class
]

{ #category : 'testing' }
MtMeteorScoreEntry >> isMethodEntry [
	^ self unit = #method
]

{ #category : 'accessing' }
MtMeteorScoreEntry >> points [
	^ points
]

{ #category : 'printing' }
MtMeteorScoreEntry >> printOn: aStream [
	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self ruleName;
		nextPutAll: ' ';
		print: self riskGrade;
		nextPutAll: ' ';
		print: self points;
		nextPut: $)
]

{ #category : 'accessing' }
MtMeteorScoreEntry >> riskGrade [
	^ riskGrade
]

{ #category : 'accessing' }
MtMeteorScoreEntry >> ruleName [
	^ ruleName
]

{ #category : 'accessing' }
MtMeteorScoreEntry >> unit [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
MtMeteorScoreEntry >> value [
	^ value
]

{ #category : 'accessing' }
MtMeteorScoreEntry >> weight [
	^ weight
]
