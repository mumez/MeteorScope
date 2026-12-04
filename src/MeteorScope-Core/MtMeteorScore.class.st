"
I compute the meteor score of a single class: a penalty score that is 0 when nothing stands out and grows with the size and complexity that make the class a good place to start refactoring. I always score a class, never a metaclass: given a metaclass, I score its instance side.

Responsibility:
- Apply each of my rules (MtMeteorScoreRule) to the class and answer the penalized items with their points and evidence (#breakdown), and the total (#score)
- Grade class rules on the class's own values (via MtClassMetrics); shared pools are not graded on rules that exempt them (classSideState)
- Grade method rules on the target methods (via MtMethodMetrics): the item earns the points of the worst method, overflow included, plus 0.5 for each other method graded b or above, capped at 9. One method may be penalized by several items
- Choose the target methods (#targetMethods): the methods of both the instance side and the class side that belong to the class's own package and do not come from a trait, minus those MtMethodMetrics >> #isExcludedFromScore rejects (literal-only, no statements, primitive, FFI call)
- Leave out whole classes that are not scored (#isExcludedFromScore, #exclusionReasons): traits, and the FFI type classes MtClassMetrics >> #isExcludedFromScore reports

Collaborators:
- MtMeteorScoreRule: one item each, with its value selectors, unit, thresholds and weight; MtMeteorScore class >> #defaultRules builds the default set
- MtClassMetrics: supplies the class values, the FFI type and SharedPool tests, and the FFI type roots (#ffiTypeRoots:)
- MtMethodMetrics: supplies the method values and the method exclusion rules

Public API and Key Messages:
- MtMeteorScore class >> on: aClass - a score for aClass (a metaclass is replaced by its instance side)
- MtMeteorScore class >> defaultRules - a fresh Array of the default rules (thresholds decided in the 2026-12 survey, every weight 1.0)
- #score - the sum of the points of all items in #breakdown; 0 for an excluded class
- #breakdown - a Dictionary {item name -> entry} holding only the penalized items; empty for an excluded class. Each entry is a Dictionary with #unit (#class or #method), #value, #grade (#a, #b or #c), #points (weighted, overflow and spread included) and #weight; method items also have #worstSelector, #worstSide (#instance or #class) and #othersAtLeastB (other target methods graded b or above). Among equally bad methods the worst is the first in #targetMethods order
- #targetMethods - the scored CompiledMethods, instance side first, each side sorted by selector; empty for an excluded class
- #isExcludedFromScore, #exclusionReasons - #(#trait) for a trait, #(#ffiType) for an FFI type class, otherwise empty
- #rules / #rules: - the rules applied (the default rules unless set); change a rule's #weight: to reweight an item
- #ffiTypeRoots: aCollection - forwarded to MtClassMetrics, to choose which classes count as FFI type roots
- #subject - the scored Class (always the instance side)

Example:
  meteor := MtMeteorScore on: PNGReadWriter.
  meteor score.  ""e.g. 48""
  meteor breakdown at: #linesOfCode.
  ""=> a Dictionary like {#unit -> #method. #value -> 66. #grade -> #c. #points -> 18.0. #weight -> 1.0. #worstSelector -> #copyPixelsGray:. #worstSide -> #instance. #othersAtLeastB -> 20}""
  meteor isExcludedFromScore.

The breakdown holds only Symbols and Numbers, so it converts directly to STON or JSON.

Internal Representation:
- targetClass - the Class being scored (always the instance side)
- classMetrics - the MtClassMetrics of targetClass, created on first use
- rules - the MtMeteorScoreRules to apply; nil until first used, then the default rules unless set with #rules:
"
Class {
	#name : 'MtMeteorScore',
	#superclass : 'Object',
	#instVars : [
		'targetClass',
		'classMetrics',
		'rules'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'constants' }
MtMeteorScore class >> defaultRules [
	"Thresholds (a b c: a value at or above a threshold earns that grade) decided from a survey of Pharo 14.0 build 792 (the Pharo image plus Soil, Seaside and Toplo, measured 2026-12-03); see docs/internal-memo/meteor-score-survey-results.md. Every weight starts at 1.0."

	^ {
		  (self classRule: #totalMethods selectors: #( #numberOfMethods #numberOfClassMethods ) thresholds: #( 30 50 100 )).
		  (self classRule: #numberOfVariables selectors: #( #numberOfVariables ) thresholds: #( 5 8 12 )).
		  ((self classRule: #classSideState selectors: #( #numberOfClassVariables #numberOfClassInstanceVariables ) thresholds: #( 3 6 10 ))
			   exemptsSharedPools: true;
			   yourself).
		  (self classRule: #depthInProject selectors: #( #depthInProject ) thresholds: #( 4 5 7 )).
		  (self methodRule: #linesOfCode selectors: #( #linesOfCode ) thresholds: #( 20 25 50 )).
		  (self methodRule: #numberOfArguments selectors: #( #numberOfArguments ) thresholds: #( 4 5 7 )).
		  (self methodRule: #numberOfTemporaryVariables selectors: #( #numberOfTemporaryVariables ) thresholds: #( 5 7 10 )).
		  (self methodRule: #nestingDepth selectors: #( #nestingDepth ) thresholds: #( 3 4 6 )).
		  (self methodRule: #numberOfIfTrueIfFalse selectors: #( #numberOfIfTrueIfFalse ) thresholds: #( 3 4 6 )).
		  (self methodRule: #numInheritedVariables selectors: #( #inheritedVariables ) thresholds: #( 3 5 8 )) }
]

{ #category : 'private' }
MtMeteorScore class >> classRule: aSymbol selectors: anArray thresholds: aThresholdArray [
	^ MtMeteorScoreRule
		  name: aSymbol
		  unit: #class
		  valueSelectors: anArray
		  thresholds: aThresholdArray
]

{ #category : 'private' }
MtMeteorScore class >> methodRule: aSymbol selectors: anArray thresholds: aThresholdArray [
	^ MtMeteorScoreRule
		  name: aSymbol
		  unit: #method
		  valueSelectors: anArray
		  thresholds: aThresholdArray
]

{ #category : 'instance creation' }
MtMeteorScore class >> on: aClass [
	^ self new
		  targetClass: aClass instanceSide;
		  yourself
]

{ #category : 'accessing' }
MtMeteorScore >> breakdown [
	| breakdown methodMetrics |
	breakdown := Dictionary new.
	self isExcludedFromScore ifTrue: [ ^ breakdown ].
	methodMetrics := self targetMethods collect: [ :each | MtMethodMetrics on: each ].
	self rules do: [ :rule |
		(rule isClassRule
			 ifTrue: [ self classEntryFor: rule ]
			 ifFalse: [ self methodEntryFor: rule in: methodMetrics ]) ifNotNil: [ :entry |
			breakdown at: rule name put: entry ] ].
	^ breakdown
]

{ #category : 'private' }
MtMeteorScore >> classEntryFor: aRule [
	| value grade |
	(aRule exemptsSharedPools and: [ self classMetrics isSharedPool ]) ifTrue: [ ^ nil ].
	value := aRule valueIn: self classMetrics.
	grade := aRule gradeOf: value.
	grade ifNil: [ ^ nil ].
	^ Dictionary newFrom: {
			  (#unit -> #class).
			  (#value -> value).
			  (#grade -> grade).
			  (#points -> (aRule classItemPointsOf: value)).
			  (#weight -> aRule weight) }
]

{ #category : 'private' }
MtMeteorScore >> classMetrics [
	^ classMetrics ifNil: [ classMetrics := MtClassMetrics on: self targetClass ]
]

{ #category : 'testing' }
MtMeteorScore >> exclusionReasons [
	self targetClass isTrait ifTrue: [ ^ #( #trait ) ].
	^ self classMetrics exclusionReasons
]

{ #category : 'accessing' }
MtMeteorScore >> ffiTypeRoots: aCollectionOfClasses [
	self classMetrics ffiTypeRoots: aCollectionOfClasses
]

{ #category : 'testing' }
MtMeteorScore >> isExcludedFromScore [
	^ self exclusionReasons notEmpty
]

{ #category : 'private' }
MtMeteorScore >> isTargetMethod: aCompiledMethod [
	^ aCompiledMethod package == self targetClass package and: [
		  aCompiledMethod isFromTrait not and: [
			  (MtMethodMetrics on: aCompiledMethod) isExcludedFromScore not ] ]
]

{ #category : 'private' }
MtMeteorScore >> methodEntryFor: aRule in: aCollectionOfMethodMetrics [
	"Find the worst graded method for aRule and count the other methods graded b or above, then build the breakdown entry; answer nil if no method is graded."

	| worstMetrics worstValue others |
	worstValue := 0.
	others := 0.
	aCollectionOfMethodMetrics do: [ :each |
		| value |
		value := aRule valueIn: each.
		(aRule isAtLeastB: value) ifTrue: [ others := others + 1 ].
		((aRule gradeOf: value) notNil and: [ worstMetrics isNil or: [ value > worstValue ] ])
			ifTrue: [
				worstMetrics := each.
				worstValue := value ] ].
	worstMetrics ifNil: [ ^ nil ].
	(aRule isAtLeastB: worstValue) ifTrue: [ others := others - 1 ].
	^ self
		  breakdownEntryFor: aRule
		  worstMethod: worstMetrics subject
		  value: worstValue
		  others: others
]

{ #category : 'private' }
MtMeteorScore >> breakdownEntryFor: aRule worstMethod: aCompiledMethod value: aNumber others: aCount [
	^ Dictionary newFrom: {
			  (#unit -> #method).
			  (#value -> aNumber).
			  (#grade -> (aRule gradeOf: aNumber)).
			  (#points -> (aRule methodItemPointsOf: aNumber othersAtLeastB: aCount)).
			  (#weight -> aRule weight).
			  (#worstSelector -> aCompiledMethod selector).
			  (#worstSide -> (self sideOf: aCompiledMethod)).
			  (#othersAtLeastB -> aCount) }
]

{ #category : 'accessing' }
MtMeteorScore >> rules [
	^ rules ifNil: [ rules := self class defaultRules ]
]

{ #category : 'accessing' }
MtMeteorScore >> rules: aCollectionOfRules [
	rules := aCollectionOfRules
]

{ #category : 'accessing' }
MtMeteorScore >> score [
	^ self breakdown values inject: 0 into: [ :sum :each | sum + (each at: #points) ]
]

{ #category : 'private' }
MtMeteorScore >> sideOf: aCompiledMethod [
	^ aCompiledMethod methodClass isClassSide
		  ifTrue: [ #class ]
		  ifFalse: [ #instance ]
]

{ #category : 'accessing' }
MtMeteorScore >> subject [
	^ self targetClass
]

{ #category : 'accessing' }
MtMeteorScore >> targetClass [
	^ targetClass
]

{ #category : 'private' }
MtMeteorScore >> targetClass: aClass [
	targetClass := aClass
]

{ #category : 'accessing' }
MtMeteorScore >> targetMethods [
	self isExcludedFromScore ifTrue: [ ^ #(  ) ].
	^ { self targetClass. self targetClass classSide } flatCollect: [ :behavior |
		  (behavior methods select: [ :each | self isTargetMethod: each ])
			  asSortedCollection: [ :a :b | a selector < b selector ] ]
]
