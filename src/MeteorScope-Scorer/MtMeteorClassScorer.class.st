"
I compute the meteor score of one class result: a class as collected within one package by MtMetricsCollector, with the methods that package owns on it as children. When the package only extends the class (#isExtension), I score the extension part: my children are the extension methods the package adds (their number is my class result's children size), and only the method rules apply. The score is a penalty that is 0 when nothing stands out and grows with the size and complexity that make the class a good place to start refactoring.

Responsibility:
- Apply each of my rules (MtMeteorScoreRule) to my class result and answer the penalized items as score entries (#breakdown), and the total of their points (#score)
- Grade class rules on the class result's values; shared pools are not graded on rules that exempt them (classSideState). Class rules are not applied to an extension part, because the class result's values describe the whole class
- Grade method rules on the target methods' results: the item earns the points of the worst method, overflow included, plus 0.5 for each other method graded middle or high risk, capped at 9. One method may be penalized by several items
- Choose the target methods (#targetMethods): the children of my class result (the methods my package owns on the class, trait-provided methods excluded; for an extension, the extension methods my package adds, never those of other packages), minus those my exclusion policy rejects (literal-only, no statements, primitive, FFI call)
- Leave out whole class results that are not scored (#isExcludedFromScore, #exclusionReasons), as my exclusion policy reports for the class within my package: traits and FFI type classes (also when only extended), test-related classes (#testRelated, also a test package's extensions) when the policy excludes them (the default), and extensions (#extension) when the policy excludes them

Collaborators:
- MtMetricsResults: my class result and its method children supply every value I grade
- MtMeteorScoreRule: one item each, with its value selectors, unit, thresholds and weight
- MtMeteorScoreExclusion: decides which classes (within my package) and methods are excluded, whether my package only extends the class, and which classes are shared pools
- MtMeteorClassScoreEntry, MtMeteorMethodScoreEntry (subclasses of MtMeteorScoreEntry): the score of one class or method item, kept in #breakdown
- MtMeteorScorer: creates us for every class result of its packages (#classScorers) or for one class (#classScorerOf:in:, #classScorerOf:), and hands us its rules and exclusion policy

Public API and Key Messages:
- MtMeteorClassScorer class >> on: aClassResults in: aPackage - a scorer for aClassResults (type #class) collected within aPackage
- #score - the sum of the points of all entries in #breakdown; 0 for an excluded class result
- #breakdown - a Dictionary {item name -> entry} holding only the penalized items; empty for an excluded class result. Each entry is an MtMeteorClassScoreEntry or an MtMeteorMethodScoreEntry with #unit, #value, #riskGrade (#low, #middle or #high), #points (weighted, overflow and spread included) and #weight; method entries also have #worstSelector, #worstSide (#instance or #class) and #otherMiddleOrHighRiskMethodsCount. Among equally bad methods the worst is the first in #targetMethods order
- #targetMethods - the scored CompiledMethods in the order of my class result's children (instance side first, each side sorted by selector); empty for an excluded class result
- #exclusionReasons - my exclusion policy's #exclusionReasonsOfClass:in: for the class within my package: #(#trait) or #(#ffiType), then #testRelated when the policy excludes test-related classes and the class is test related within my package (#isTestRelated:in:), then #extension when the policy excludes extensions and my package only extends the class; empty when the class result is scored
- #isExtension - true if my package only extends the class; then only the method rules grade the extension part
- #isExcludedFromScore - true if my exclusion policy excludes the class within my package (#isExcludedClass:in:), i.e. #exclusionReasons is not empty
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
  (MtMeteorScorer classScorerOf: Object in: aPackageExtendingObject) isExtension.  ""true""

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

{ #category : 'private' }
MtMeteorClassScorer >> appliedRules [
	"Class rules grade values of the whole class, so an extension part is graded by the method rules only."

	^ self isExtension
		  ifTrue: [ self rules select: [ :each | each isMethodRule ] ]
		  ifFalse: [ self rules ]
]

{ #category : 'accessing' }
MtMeteorClassScorer >> breakdown [
	| breakdown methodResults |
	breakdown := Dictionary new.
	self isExcludedFromScore ifTrue: [ ^ breakdown ].
	methodResults := self targetMethodResults.
	self appliedRules do: [ :rule |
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
	^ self exclusion exclusionReasonsOfClass: self subject in: self package
]

{ #category : 'testing' }
MtMeteorClassScorer >> isExcludedFromScore [
	^ self exclusion isExcludedClass: self subject in: self package
]

{ #category : 'testing' }
MtMeteorClassScorer >> isExtension [
	"True if my package only extends the class, which another package defines."

	^ self exclusion isExtension: self subject in: self package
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
	"The results of the methods to score, extension methods included: none if the class result is excluded as a whole, otherwise my children minus the excluded methods."

	self isExcludedFromScore ifTrue: [ ^ #(  ) ].
	^ (self results children reject: [ :each | self exclusion isExcludedMethod: each subject ]) asArray
]

{ #category : 'accessing' }
MtMeteorClassScorer >> targetMethods [
	^ self targetMethodResults collect: [ :each | each subject ]
]
