"
I am the score of one method item of the meteor score (e.g. linesOfCode): the value of the worst target method graded by a method rule, with the weighted points it earns, which include the spread for the other target methods graded middle or high risk.

Responsibility:
- Hold the score of a method rule applied to the target methods of a class (see MtMeteorScoreEntry)
- Hold the evidence: the worst method's selector and side, and the number of other target methods graded middle or high risk

Collaborators:
- MtMeteorScoreRule: a method rule (#isMethodRule) that grades my value and computes my points with the spread
- MtMeteorClassScorer: finds the worst method, counts the others and creates me in #breakdown

Public API and Key Messages:
- MtMeteorMethodScoreEntry class >> rule: aRule worstMethod: aCompiledMethod value: aNumber otherMiddleOrHighRiskMethodsCount: anInteger - my score; aRule must grade aNumber
- #unit - always #method
- #worstSelector - the selector of the worst method
- #worstSide - #instance or #class, the side the worst method is defined on
- #otherMiddleOrHighRiskMethodsCount - the number of other target methods graded middle or high risk
- the readers and #asDictionary of MtMeteorScoreEntry; #asDictionary also holds the three keys above

Example:
  entry := (MtMeteorScorer classScorerOf: PNGReadWriter) breakdown at: #linesOfCode.
  entry worstSelector.  ""#copyPixelsGray:""
  entry otherMiddleOrHighRiskMethodsCount.  ""20""

Internal Representation:
- worstSelector - a Symbol
- worstSide - #instance or #class
- otherMiddleOrHighRiskMethodsCount - a non-negative Integer
"
Class {
	#name : 'MtMeteorMethodScoreEntry',
	#superclass : 'MtMeteorScoreEntry',
	#instVars : [
		'worstSelector',
		'worstSide',
		'otherMiddleOrHighRiskMethodsCount'
	],
	#category : 'MeteorScope-Scorer',
	#package : 'MeteorScope-Scorer'
}

{ #category : 'instance creation' }
MtMeteorMethodScoreEntry class >> rule: aRule worstMethod: aCompiledMethod value: aNumber otherMiddleOrHighRiskMethodsCount: anInteger [
	^ self new
		  initRule: aRule
		  worstMethod: aCompiledMethod
		  value: aNumber
		  otherMiddleOrHighRiskMethodsCount: anInteger;
		  yourself
]

{ #category : 'private' }
MtMeteorMethodScoreEntry >> associations [
	^ super associations , {
		  (#worstSelector -> self worstSelector).
		  (#worstSide -> self worstSide).
		  (#otherMiddleOrHighRiskMethodsCount -> self otherMiddleOrHighRiskMethodsCount) }
]

{ #category : 'initialization' }
MtMeteorMethodScoreEntry >> initRule: aRule worstMethod: aCompiledMethod value: aNumber otherMiddleOrHighRiskMethodsCount: anInteger [
	self
		initRule: aRule
		value: aNumber
		points: (aRule methodItemPointsOf: aNumber consideringSpreadPointsFor: anInteger).
	worstSelector := aCompiledMethod selector.
	worstSide := aCompiledMethod methodClass isClassSide
		             ifTrue: [ #class ]
		             ifFalse: [ #instance ].
	otherMiddleOrHighRiskMethodsCount := anInteger
]

{ #category : 'accessing' }
MtMeteorMethodScoreEntry >> otherMiddleOrHighRiskMethodsCount [
	^ otherMiddleOrHighRiskMethodsCount
]

{ #category : 'accessing' }
MtMeteorMethodScoreEntry >> unit [
	^ #method
]

{ #category : 'accessing' }
MtMeteorMethodScoreEntry >> worstSelector [
	^ worstSelector
]

{ #category : 'accessing' }
MtMeteorMethodScoreEntry >> worstSide [
	^ worstSide
]
