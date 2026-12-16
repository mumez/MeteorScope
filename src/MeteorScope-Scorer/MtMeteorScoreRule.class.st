"
I am one item of the meteor score, held as data: which value to read, whether it is measured per class or per method, the low/middle/high risk thresholds and the weight. I grade a value by risk and turn it into points; MtMeteorScorer applies me to a class and its methods.

Responsibility:
- Read my value from the results of a class or a method (#valueIn:): the sum of the values of my value selectors, where a collection value counts by its size
- Grade a value by risk (#riskGradeOf:): #high, #middle or #low when the value is at or above that threshold, nil below the low threshold
- Turn a value into grade points (#pointsOf:): low = 1, middle = 3, high = 9, plus 3 for each doubling of the high threshold the value reaches (3 x floor(log2(value / high threshold)))
- Compute the weighted points of a class item (#classItemPointsOf:) and of a method item (#methodItemPointsOf:consideringSpreadPointsFor:), the latter adding a spread of 0.5 per other target method graded middle or high risk, capped at 9 (#spreadPointsFor:)
- Tell whether shared pools are exempt from me (#exemptsSharedPools)

Collaborators:
- MtMetricsResults: the class or method results my values are read from (class rules and method rules respectively); my value selectors name metrics that MtClassMetrics or MtMethodMetrics collect
- MtMeteorClassScorer: applies us to one class result
- MtMeteorScorer: holds a collection of us (MtMeteorScorer class >> #defaultRules) and hands it to its class scorers

Public API and Key Messages:
- MtMeteorScoreRule class >> name: aSymbol unit: #class or #method valueSelectors: anArray thresholds: #(low middle high) - a rule with weight 1.0
- MtMeteorScoreRule class >> gradePoints - the Dictionary {risk grade -> points}
- #name, #unit, #valueSelectors, #thresholds, #weight / #weight:, #exemptsSharedPools / #exemptsSharedPools:
- #isClassRule, #isMethodRule
- #valueIn: aResults - my value for the subject of aResults (an MtMetricsResults); a selector that is not among its metrics signals KeyNotFound
- #riskGradeOf: aNumber - #low, #middle, #high or nil
- #isMiddleOrHighRisk: aNumber - true for risk grades middle and high
- #pointsOf: aNumber - unweighted grade points including the overflow beyond the high threshold (0 below low)
- #spreadPointsFor: otherMiddleOrHighRiskMethodsCount - min(9, otherMiddleOrHighRiskMethodsCount / 2)
- #classItemPointsOf: aNumber - (pointsOf: aNumber) x weight
- #methodItemPointsOf: worstValue consideringSpreadPointsFor: otherMiddleOrHighRiskMethodsCount - ((pointsOf: worstValue) + (spreadPointsFor: otherMiddleOrHighRiskMethodsCount)) x weight

Example:
  rule := MtMeteorScoreRule name: #numberOfArguments unit: #method valueSelectors: #(#numberOfArguments) thresholds: #(4 5 7).
  rule riskGradeOf: 5.  ""#middle""
  rule pointsOf: 14.  ""12: high risk (9) plus one doubling of 7 (3)""
  rule methodItemPointsOf: 14 consideringSpreadPointsFor: 3.  ""13.5""
  rule valueIn: (MtMethodMetrics on: OrderedCollection >> #add:) collectAll.

Internal Representation:
- gradePoints (class-side instance variable) - the cached Dictionary {risk grade -> points} answered by #gradePoints (low 1, middle 3, high 9); reset by MtMeteorScoreRule class >> #initialize
- name - the item name used as the key of MtMeteorScorer >> #breakdown (e.g. #totalMethods)
- unit - #class or #method
- valueSelectors - an Array of metric selectors (the 'metrics' category of the facade of my unit), read from the results
- thresholds - an Array of the low, middle and high risk thresholds, ascending
- weight - a Number multiplied into my points (1.0 by default)
- exemptsSharedPools - true if SharedPool subclasses are not graded on me (false by default)
"
Class {
	#name : 'MtMeteorScoreRule',
	#superclass : 'Object',
	#instVars : [
		'name',
		'unit',
		'valueSelectors',
		'thresholds',
		'weight',
		'exemptsSharedPools'
	],
	#classInstVars : [
		'gradePoints'
	],
	#category : 'MeteorScope-Scorer',
	#package : 'MeteorScope-Scorer'
}

{ #category : 'accessing' }
MtMeteorScoreRule class >> gradePoints [
	"The points of each risk grade, shared by every rule and built once."

	^ gradePoints ifNil: [
		  gradePoints := {
			                 (#low -> 1).
			                 (#middle -> 3).
			                 (#high -> 9) } asDictionary ]
]

{ #category : 'class initialization' }
MtMeteorScoreRule class >> initialize [
	gradePoints := nil
]

{ #category : 'instance creation' }
MtMeteorScoreRule class >> name: aSymbol unit: aUnitSymbol valueSelectors: anArray thresholds: aThresholdArray [
	^ self new
		  initName: aSymbol
		  unit: aUnitSymbol
		  valueSelectors: anArray
		  thresholds: aThresholdArray;
		  yourself
]

{ #category : 'actions' }
MtMeteorScoreRule >> classItemPointsOf: aNumber [
	^ (self pointsOf: aNumber) * self weight
]

{ #category : 'accessing' }
MtMeteorScoreRule >> exemptsSharedPools [
	^ exemptsSharedPools
]

{ #category : 'accessing' }
MtMeteorScoreRule >> exemptsSharedPools: aBoolean [
	exemptsSharedPools := aBoolean
]

{ #category : 'actions' }
MtMeteorScoreRule >> riskGradeOf: aNumber [
	aNumber >= self thresholds third ifTrue: [ ^ #high ].
	aNumber >= self thresholds second ifTrue: [ ^ #middle ].
	aNumber >= self thresholds first ifTrue: [ ^ #low ].
	^ nil
]

{ #category : 'accessing' }
MtMeteorScoreRule >> gradePoints [
	^ self class gradePoints
]

{ #category : 'testing' }
MtMeteorScoreRule >> isMiddleOrHighRisk: aNumber [
	^ aNumber >= self thresholds second
]

{ #category : 'testing' }
MtMeteorScoreRule >> isClassRule [
	^ self unit = #class
]

{ #category : 'testing' }
MtMeteorScoreRule >> isMethodRule [
	^ self unit = #method
]

{ #category : 'actions' }
MtMeteorScoreRule >> methodItemPointsOf: worstValue consideringSpreadPointsFor: otherMiddleOrHighRiskMethodsCount [
	"Answer the weighted points of a method item: the points of the worst method plus the spread for the other target methods graded middle or high risk."

	^ ((self pointsOf: worstValue) + (self spreadPointsFor: otherMiddleOrHighRiskMethodsCount)) * self weight
]

{ #category : 'accessing' }
MtMeteorScoreRule >> name [
	^ name
]

{ #category : 'private' }
MtMeteorScoreRule >> overflowDoublingsOf: aNumber [
	"Answer floor(log2(aNumber / high threshold)) for aNumber >= the high threshold, computed without floating point."

	| doublings limit |
	doublings := 0.
	limit := self thresholds third * 2.
	[ aNumber >= limit ] whileTrue: [
		doublings := doublings + 1.
		limit := limit * 2 ].
	^ doublings
]

{ #category : 'computing' }
MtMeteorScoreRule >> overflowStep [
	"Points added for each doubling of the high threshold: the points of risk grade middle."

	^ self gradePoints at: #middle
]

{ #category : 'actions' }
MtMeteorScoreRule >> pointsOf: aNumber [
	| grade |
	grade := self riskGradeOf: aNumber.
	grade ifNil: [ ^ 0 ].
	grade = #high ifFalse: [ ^ self gradePoints at: grade ].
	^ (self gradePoints at: #high) + (self overflowStep * (self overflowDoublingsOf: aNumber))
]

{ #category : 'initialization' }
MtMeteorScoreRule >> initName: aSymbol unit: aUnitSymbol valueSelectors: anArray thresholds: aThresholdArray [
	name := aSymbol.
	unit := aUnitSymbol.
	valueSelectors := anArray.
	thresholds := aThresholdArray.
	weight := 1.0.
	exemptsSharedPools := false
]

{ #category : 'computing' }
MtMeteorScoreRule >> spreadCap [
	"The spread of a method item never exceeds the points of risk grade high."

	^ self gradePoints at: #high
]

{ #category : 'constants' }
MtMeteorScoreRule >> spreadPerMethod [
	^ 1 / 2
]

{ #category : 'actions' }
MtMeteorScoreRule >> spreadPointsFor: otherMiddleOrHighRiskMethodsCount [
	"Answer the spread added to a method item for the other target methods graded middle or high risk."

	^ otherMiddleOrHighRiskMethodsCount * self spreadPerMethod min: self spreadCap
]

{ #category : 'accessing' }
MtMeteorScoreRule >> thresholds [
	^ thresholds
]

{ #category : 'accessing' }
MtMeteorScoreRule >> unit [
	^ unit
]

{ #category : 'actions' }
MtMeteorScoreRule >> valueIn: aResults [
	"Answer the sum of my value selectors' values in aResults (an MtMetricsResults); a collection value counts by its size. Each selector must be a metric collected into aResults, otherwise KeyNotFound is signaled."

	^ self valueSelectors inject: 0 into: [ :sum :each |
		  | value |
		  value := aResults at: each.
		  sum + (value isCollection
			   ifTrue: [ value size ]
			   ifFalse: [ value ]) ]
]

{ #category : 'accessing' }
MtMeteorScoreRule >> valueSelectors [
	^ valueSelectors
]

{ #category : 'accessing' }
MtMeteorScoreRule >> weight [
	^ weight
]

{ #category : 'accessing' }
MtMeteorScoreRule >> weight: aNumber [
	weight := aNumber
]
