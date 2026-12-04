"
I am one item of the meteor score, held as data: which value to read, whether it is measured per class or per method, the a/b/c thresholds and the weight. I grade a value and turn it into points; MtMeteorScore applies me to a class and its methods.

Responsibility:
- Read my value from a metrics facade (#valueIn:): the sum of the answers to my value selectors, where a collection answer counts by its size
- Grade a value (#gradeOf:): #c, #b or #a when the value is at or above that threshold, nil below a
- Turn a value into grade points (#pointsOf:): a = 1, b = 3, c = 9, plus 3 for each doubling of the c threshold the value reaches (3 x floor(log2(value / c)))
- Compute the weighted points of a class item (#classItemPointsOf:) and of a method item (#methodItemPointsOf:othersAtLeastB:), the latter adding a spread of 0.5 per other method graded b or above, capped at 9 (#spreadPointsFor:)
- Tell whether shared pools are exempt from me (#exemptsSharedPools)

Collaborators:
- MtClassMetrics, MtMethodMetrics: the facades my value selectors are sent to (class rules and method rules respectively)
- MtMeteorScore: holds a collection of us (MtMeteorScore class >> #defaultRules) and applies us to a class

Public API and Key Messages:
- MtMeteorScoreRule class >> name: aSymbol unit: #class or #method valueSelectors: anArray thresholds: #(a b c) - a rule with weight 1.0
- #name, #unit, #valueSelectors, #thresholds, #weight / #weight:, #exemptsSharedPools / #exemptsSharedPools:
- #isClassRule, #isMethodRule
- #valueIn: aMetrics - my value for the subject of aMetrics
- #gradeOf: aNumber - #a, #b, #c or nil
- #isAtLeastB: aNumber - true for grades b and c
- #pointsOf: aNumber - unweighted grade points including the overflow beyond c (0 below a)
- #spreadPointsFor: aCount - min(9, aCount / 2)
- #classItemPointsOf: aNumber - (pointsOf: aNumber) x weight
- #methodItemPointsOf: worstValue othersAtLeastB: aCount - ((pointsOf: worstValue) + (spreadPointsFor: aCount)) x weight

Example:
  rule := MtMeteorScoreRule name: #numberOfArguments unit: #method valueSelectors: #(#numberOfArguments) thresholds: #(4 5 7).
  rule gradeOf: 5.  ""#b""
  rule pointsOf: 14.  ""12: grade c (9) plus one doubling of 7 (3)""
  rule methodItemPointsOf: 14 othersAtLeastB: 3.  ""13.5""
  rule valueIn: (MtMethodMetrics on: OrderedCollection >> #add:).

Internal Representation:
- GradePoints (class variable) - the cached Dictionary {grade -> points} answered by #gradePoints (a 1, b 3, c 9)
- name - the item name used as the key of MtMeteorScore >> #breakdown (e.g. #totalMethods)
- unit - #class or #method
- valueSelectors - an Array of unary selectors understood by the facade of my unit
- thresholds - an Array of the a, b and c thresholds, ascending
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
	#classVars : [
		'GradePoints'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'constants' }
MtMeteorScoreRule class >> gradePoints [
	"The points of each grade, shared by every rule and built once."

	^ GradePoints ifNil: [
		  GradePoints := Dictionary newFrom: {
				                 (#a -> 1).
				                 (#b -> 3).
				                 (#c -> 9) } ]
]

{ #category : 'instance creation' }
MtMeteorScoreRule class >> name: aSymbol unit: aUnitSymbol valueSelectors: anArray thresholds: aThresholdArray [
	^ self new
		  setName: aSymbol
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
MtMeteorScoreRule >> gradeOf: aNumber [
	aNumber >= self thresholds third ifTrue: [ ^ #c ].
	aNumber >= self thresholds second ifTrue: [ ^ #b ].
	aNumber >= self thresholds first ifTrue: [ ^ #a ].
	^ nil
]

{ #category : 'constants' }
MtMeteorScoreRule >> gradePoints [
	^ self class gradePoints
]

{ #category : 'testing' }
MtMeteorScoreRule >> isAtLeastB: aNumber [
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
MtMeteorScoreRule >> methodItemPointsOf: worstValue othersAtLeastB: aCount [
	^ ((self pointsOf: worstValue) + (self spreadPointsFor: aCount)) * self weight
]

{ #category : 'accessing' }
MtMeteorScoreRule >> name [
	^ name
]

{ #category : 'private' }
MtMeteorScoreRule >> overflowDoublingsOf: aNumber [
	"Answer floor(log2(aNumber / c)) for aNumber >= c, computed without floating point."

	| doublings limit |
	doublings := 0.
	limit := self thresholds third * 2.
	[ aNumber >= limit ] whileTrue: [
		doublings := doublings + 1.
		limit := limit * 2 ].
	^ doublings
]

{ #category : 'constants' }
MtMeteorScoreRule >> overflowStep [
	"Points added for each doubling of the c threshold: the points of grade b."

	^ self gradePoints at: #b
]

{ #category : 'actions' }
MtMeteorScoreRule >> pointsOf: aNumber [
	| grade |
	grade := self gradeOf: aNumber.
	grade ifNil: [ ^ 0 ].
	grade = #c ifFalse: [ ^ self gradePoints at: grade ].
	^ (self gradePoints at: #c) + (self overflowStep * (self overflowDoublingsOf: aNumber))
]

{ #category : 'private' }
MtMeteorScoreRule >> setName: aSymbol unit: aUnitSymbol valueSelectors: anArray thresholds: aThresholdArray [
	name := aSymbol.
	unit := aUnitSymbol.
	valueSelectors := anArray.
	thresholds := aThresholdArray.
	weight := 1.0.
	exemptsSharedPools := false
]

{ #category : 'constants' }
MtMeteorScoreRule >> spreadCap [
	"The spread of a method item never exceeds the points of grade c."

	^ self gradePoints at: #c
]

{ #category : 'constants' }
MtMeteorScoreRule >> spreadPerMethod [
	^ 1 / 2
]

{ #category : 'actions' }
MtMeteorScoreRule >> spreadPointsFor: aCount [
	^ aCount * self spreadPerMethod min: self spreadCap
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
MtMeteorScoreRule >> valueIn: aMetrics [
	^ self valueSelectors inject: 0 into: [ :sum :each |
		  | value |
		  value := aMetrics perform: each.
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
