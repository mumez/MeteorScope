"
I compute the meteor score of one class result: a class as collected within one package by MtMetricsCollector, with the methods that package owns on it as children. The score is a penalty that is 0 when nothing stands out and grows with the size and complexity that make the class a good place to start refactoring.

Responsibility:
- Apply each of my rules (MtMeteorScoreRule) to my class result and answer the penalized items as score entries (#breakdown), and the total of their points (#score)
- Grade class rules on the class result's values; shared pools are not graded on rules that exempt them (classSideState)
- Grade method rules on the target methods' results: the item earns the points of the worst method, overflow included, plus 0.5 for each other method graded middle or high risk, capped at 9. One method may be penalized by several items
- Choose the target methods (#targetMethods): the children of my class result (the methods my package owns on the class, trait-provided methods excluded), minus those my exclusion policy rejects (literal-only, no statements, primitive, FFI call)
- Leave out whole class results that are not scored (#isExcludedFromScore, #exclusionReasons): traits and FFI type classes, as my exclusion policy reports, and classes my package only extends (#extension)

Collaborators:
- MtMetricsResults: my class result and its method children supply every value I grade
- MtMeteorScoreRule: one item each, with its value selectors, unit, thresholds and weight
- MtMeteorScoreExclusion: decides which classes and methods are excluded and which classes are shared pools
- MtMeteorClassScoreEntry, MtMeteorMethodScoreEntry (subclasses of MtMeteorScoreEntry): the score of one class or method item, kept in #breakdown
- MtMeteorScorer: creates us for every class result of its packages (#classScorers) or for one class (#classScorerOf:), and hands us its rules and exclusion policy

Public API and Key Messages:
- MtMeteorClassScorer class >> on: aClassResults in: aPackage - a scorer for aClassResults (type #class) collected within aPackage
- #score - the sum of the points of all entries in #breakdown; 0 for an excluded class result
- #breakdown - a Dictionary {item name -> entry} holding only the penalized items; empty for an excluded class result. Each entry is an MtMeteorClassScoreEntry or an MtMeteorMethodScoreEntry with #unit, #value, #riskGrade (#low, #middle or #high), #points (weighted, overflow and spread included) and #weight; method entries also have #worstSelector, #worstSide (#instance or #class) and #otherMiddleOrHighRiskMethodsCount. Among equally bad methods the worst is the first in #targetMethods order
- #targetMethods - the scored CompiledMethods in the order of my class result's children (instance side first, each side sorted by selector); empty for an excluded class result
- #exclusionReasons - #(#trait) or #(#ffiType) from my exclusion policy, followed by #extension when the class does not belong to my package; empty when the class result is scored
- #isExcludedFromScore - true if #exclusionReasons is not empty
- #subject - the scored Class (always the instance side)
- #package - the Package my class result was collected in
- #results - my class result
- #rules / #rules: - the rules applied (the default rules unless set); change a rule's #weight: to reweight an item
- #exclusion / #exclusion: - the exclusion policy (a new MtMeteorScoreExclusion unless set)

Example:
  meteor := MtMeteorScorer classScorerOf: PNGReadWriter.
  meteor score.  ""e.g. 48""
  (meteor breakdown at: #linesOfCode) asDictionary.
  ""=> a Dictionary like {#unit -> #method. #value -> 66. #riskGrade -> #high. #points -> 18.0. #weight -> 1.0. #worstSelector -> #copyPixelsGray:. #worstSide -> #instance. #otherMiddleOrHighRiskMethodsCount -> 20}""
  meteor isExcludedFromScore.

An entry's #asDictionary holds only Symbols and Numbers, so it converts directly to STON or JSON.

Internal Representation:
- results - the class-type MtMetricsResults being scored; its children are method-type results
- package - the Package the results were collected in
- rules - the MtMeteorScoreRules to apply; nil until first used, then the default rules unless set with #rules:
- exclusion - the MtMeteorScoreExclusion; nil until first used, then a new one unless set with #exclusion:
"
Class {
	#name : 'MtMeteorClassScorer',
	#superclass : 'Object',
	#instVars : [
		'results',
		'package',
		'rules',
		'exclusion'
	],
	#category : 'MeteorScope-Scorer',
	#package : 'MeteorScope-Scorer'
}

{ #category : 'instance creation' }
MtMeteorClassScorer class >> on: aClassResults in: aPackage [
	^ self new
		  setResults: aClassResults package: aPackage;
		  yourself
]

{ #category : 'accessing' }
MtMeteorClassScorer >> breakdown [
	| breakdown methodResults |
	breakdown := Dictionary new.
	self isExcludedFromScore ifTrue: [ ^ breakdown ].
	methodResults := self targetMethodResults.
	self rules do: [ :rule |
		(rule isClassRule
			 ifTrue: [ self classEntryFor: rule ]
			 ifFalse: [ self methodEntryFor: rule in: methodResults ]) ifNotNil: [ :entry |
			breakdown at: rule name put: entry ] ].
	^ breakdown
]

{ #category : 'private' }
MtMeteorClassScorer >> classEntryFor: aRule [
	| value |
	(aRule exemptsSharedPools and: [ self exclusion isSharedPool: self subject ]) ifTrue: [ ^ nil ].
	value := aRule valueIn: self results.
	(aRule riskGradeOf: value) ifNil: [ ^ nil ].
	^ MtMeteorClassScoreEntry rule: aRule value: value
]

{ #category : 'accessing' }
MtMeteorClassScorer >> exclusion [
	^ exclusion ifNil: [ exclusion := MtMeteorScoreExclusion new ]
]

{ #category : 'accessing' }
MtMeteorClassScorer >> exclusion: aScoreExclusion [
	exclusion := aScoreExclusion
]

{ #category : 'accessing' }
MtMeteorClassScorer >> exclusionReasons [
	| reasons |
	reasons := self exclusion exclusionReasonsOfClass: self subject.
	^ self isExtension
		  ifTrue: [ reasons , #( #extension ) ]
		  ifFalse: [ reasons ]
]

{ #category : 'testing' }
MtMeteorClassScorer >> isExcludedFromScore [
	^ self exclusionReasons notEmpty
]

{ #category : 'testing' }
MtMeteorClassScorer >> isExtension [
	"True if my package only extends the class, which another package defines."

	^ self subject package ~= self package
]

{ #category : 'private' }
MtMeteorClassScorer >> isTargetMethodResults: aMethodResults [
	^ (self exclusion exclusionReasonsOfMethod: aMethodResults subject) isEmpty
]

{ #category : 'private' }
MtMeteorClassScorer >> methodEntryFor: aRule in: aCollectionOfMethodResults [
	"Find the worst graded method for aRule and count the other methods graded middle or high risk, then build the breakdown entry; answer nil if no method is graded."

	| worstResults worstValue otherMiddleOrHighRiskMethodsCount |
	worstValue := 0.
	otherMiddleOrHighRiskMethodsCount := 0.
	aCollectionOfMethodResults do: [ :each |
		| value |
		value := aRule valueIn: each.
		(aRule isMiddleOrHighRisk: value) ifTrue: [
			otherMiddleOrHighRiskMethodsCount := otherMiddleOrHighRiskMethodsCount + 1 ].
		((aRule riskGradeOf: value) notNil and: [ worstResults isNil or: [ value > worstValue ] ])
			ifTrue: [
				worstResults := each.
				worstValue := value ] ].
	worstResults ifNil: [ ^ nil ].
	(aRule isMiddleOrHighRisk: worstValue) ifTrue: [
		otherMiddleOrHighRiskMethodsCount := otherMiddleOrHighRiskMethodsCount - 1 ].
	^ MtMeteorMethodScoreEntry
		  rule: aRule
		  worstMethod: worstResults subject
		  value: worstValue
		  otherMiddleOrHighRiskMethodsCount: otherMiddleOrHighRiskMethodsCount
]

{ #category : 'accessing' }
MtMeteorClassScorer >> package [
	^ package
]

{ #category : 'accessing' }
MtMeteorClassScorer >> results [
	^ results
]

{ #category : 'accessing' }
MtMeteorClassScorer >> rules [
	^ rules ifNil: [ rules := MtMeteorScorer defaultRules ]
]

{ #category : 'accessing' }
MtMeteorClassScorer >> rules: aCollectionOfRules [
	rules := aCollectionOfRules
]

{ #category : 'accessing' }
MtMeteorClassScorer >> score [
	^ self breakdown values inject: 0 into: [ :sum :each | sum + each points ]
]

{ #category : 'initialization' }
MtMeteorClassScorer >> setResults: aClassResults package: aPackage [
	results := aClassResults.
	package := aPackage
]

{ #category : 'accessing' }
MtMeteorClassScorer >> subject [
	^ self results subject
]

{ #category : 'private' }
MtMeteorClassScorer >> targetMethodResults [
	self isExcludedFromScore ifTrue: [ ^ #(  ) ].
	^ (self results children select: [ :each | self isTargetMethodResults: each ]) asArray
]

{ #category : 'accessing' }
MtMeteorClassScorer >> targetMethods [
	^ self targetMethodResults collect: [ :each | each subject ]
]
