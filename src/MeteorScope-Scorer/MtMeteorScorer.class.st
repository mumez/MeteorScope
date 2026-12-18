"
I compute the meteor score of every class of a group of packages. The meteor score of a class is a penalty score that is 0 when nothing stands out and grows with the size and complexity that make the class a good place to start refactoring. I collect the packages with MtMetricsCollector and score each class result it holds with an MtMeteorClassScorer, sharing my rules and my exclusion policy with all of them.

Responsibility:
- Collect the packages to score, given as a name pattern (#packageNameMatches:), a collection of packages (#packages:), or an MtMetricsCollector that has already collected them (#collector:)
- Answer one MtMeteorClassScorer per class result of the collector (#classScorers), including the excluded ones (traits, FFI type classes, test-related classes unless my exclusion policy scores them, and extensions when it excludes them), so that the reason for each exclusion stays visible. For a class a package only extends, the class scorer grades the extension part, the extension methods that package adds, with the method rules only
- Score a single class within a given package (#classScorerOf:in:) or within its own package (#classScorerOf:)
- Hold the rules (the default rules unless set) and the exclusion policy (MtMeteorScoreExclusion) handed to every class scorer; changing either (including #shouldExcludeExtensions:, #shouldExcludeTestRelatedClasses: and #ffiTypeRoots:) drops the class scorers built so far
- Build the default rules and the rule factories

Collaborators:
- MtMetricsCollector: collects the package -> class -> method results; #resultsForClass:in: collects a single class (for an extended class, its children are the extension methods the package adds)
- MtMeteorClassScorer: scores one class result
- MtMeteorScoreRule: one item each, with its value selectors, unit, thresholds and weight
- MtMeteorScoreExclusion: the exclusion policy shared by my class scorers

Public API and Key Messages:
- MtMeteorScorer class >> packageNameMatches: aPattern - a scorer for the packages matching aPattern (see MtMetricsCollector)
- MtMeteorScorer class >> packages: aCollectionOfPackages - a scorer for the given packages
- MtMeteorScorer class >> collector: aCollector - a scorer reusing the results aCollector has collected
- MtMeteorScorer class >> classScorerOf: aClass in: aPackage - an MtMeteorClassScorer for aClass within aPackage (a metaclass is replaced by its instance side), with the default rules and exclusion policy; when aPackage only extends aClass, it scores the extension part; an error is signaled when aPackage neither defines nor extends aClass
- MtMeteorScorer class >> classScorerOf: aClass - the same within the class's own package
- MtMeteorScorer class >> defaultRules - a fresh Array of the default rules (thresholds decided in the 2026-12 survey, every weight 1.0)
- MtMeteorScorer class >> classRule:selectors:thresholds:, classRule:selectors:thresholds:exemptsSharedPools:, methodRule:selectors:thresholds: - rule factories
- #classScorers - an Array of MtMeteorClassScorer, one per class result, in the collector's order (packages sorted by name, then classes sorted by name); a class in several packages appears once per package (once for its defining package and once for each package extending it, since extensions are scored by default). Built on first use and kept until #rules:, #exclusion:, #shouldExcludeExtensions:, #shouldExcludeTestRelatedClasses: or #ffiTypeRoots: is sent
- #collector - the MtMetricsCollector holding the results
- #rules / #rules: - the rules applied (the default rules unless set); change a rule's #weight: to reweight an item
- #exclusion / #exclusion: - the exclusion policy (a new MtMeteorScoreExclusion unless set)
- #shouldExcludeExtensions: aBoolean - forwarded to the exclusion policy; true leaves the extension parts out as #extension
- #shouldExcludeTestRelatedClasses: aBoolean - forwarded to the exclusion policy; true (the default) leaves test-related classes out as #testRelated (TestCase / TestSuite / TestResource subclasses, classes of test packages and extensions by test packages), false scores them
- #ffiTypeRoots: aCollection - forwarded to the exclusion policy, to choose which classes count as FFI type roots

Example:
  scorer := MtMeteorScorer packageNameMatches: 'Soil*'.
  ""test-related classes (e.g. those of Soil-Tests) are excluded as #testRelated by default; send shouldExcludeTestRelatedClasses: false to score them""
  ""a class appears once per package that defines or extends it, so rank the whole classes only""
  scorer classScorers
    reject: [ :each | each isExcludedFromScore or: [ each isExtension ] ]
    thenCollect: [ :each | each subject -> each score ].
  ""or keep the extension parts, keyed by package too""
  scorer classScorers
    reject: [ :each | each isExcludedFromScore ]
    thenCollect: [ :each | { each package name. each subject. each score } ].
  (MtMeteorScorer classScorerOf: PNGReadWriter) score.  ""e.g. 48""
  (MtMeteorScorer classScorerOf: Object in: aPackageExtendingObject) breakdown.  ""method items of the extension part only""

Internal Representation:
- collector - the MtMetricsCollector whose class results are scored
- rules - the MtMeteorScoreRules to apply; nil until first used, then the default rules unless set with #rules:
- exclusion - the MtMeteorScoreExclusion; nil until first used, then a new one unless set with #exclusion:
- classScorers - the cached Array of MtMeteorClassScorer, or nil until first used and after the rules or the exclusion policy change
"
Class {
	#name : 'MtMeteorScorer',
	#superclass : 'Object',
	#instVars : [
		'collector',
		'rules',
		'exclusion',
		'classScorers'
	],
	#category : 'MeteorScope-Scorer',
	#package : 'MeteorScope-Scorer'
}

{ #category : 'defaults' }
MtMeteorScorer class >> defaultRules [
	"Thresholds (low middle high: a value at or above a threshold earns that risk grade) decided from a survey of Pharo 14.0 build 792 (the Pharo image plus Soil, Seaside and Toplo, measured 2026-12-03); see docs/internal-memo/meteor-score-survey-results.md. Every weight starts at 1.0."

	^ {
		  (self classRule: #totalMethods selectors: #( #numberOfMethods #numberOfClassMethods ) thresholds: #( 25 40 90 )).
		  (self classRule: #numberOfVariables selectors: #( #numberOfVariables ) thresholds: #( 5 8 12 )).
		  (self classRule: #classSideState selectors: #( #numberOfClassVariables #numberOfClassInstanceVariables ) thresholds: #( 3 6 10 ) exemptsSharedPools: true).
		  (self classRule: #depthInProject selectors: #( #depthInProject ) thresholds: #( 4 5 7 )).
		  (self methodRule: #linesOfCode selectors: #( #linesOfCode ) thresholds: #( 20 25 50 )).
		  (self methodRule: #numberOfArguments selectors: #( #numberOfArguments ) thresholds: #( 4 5 7 )).
		  (self methodRule: #numberOfTemporaryVariables selectors: #( #numberOfTemporaryVariables ) thresholds: #( 5 7 10 )).
		  (self methodRule: #nestingDepth selectors: #( #nestingDepth ) thresholds: #( 3 4 6 )).
		  (self methodRule: #numberOfIfTrueIfFalse selectors: #( #numberOfIfTrueIfFalse ) thresholds: #( 3 4 6 )).
		  (self methodRule: #numInheritedVariables selectors: #( #inheritedVariables ) thresholds: #( 3 5 8 )) }
]

{ #category : 'rule creation' }
MtMeteorScorer class >> classRule: aSymbol selectors: anArray thresholds: aThresholdArray [
	^ MtMeteorScoreRule
		  name: aSymbol
		  unit: #class
		  valueSelectors: anArray
		  thresholds: aThresholdArray
]

{ #category : 'rule creation' }
MtMeteorScorer class >> classRule: aSymbol selectors: anArray thresholds: aThresholdArray exemptsSharedPools: aBoolean [
	^ (self classRule: aSymbol selectors: anArray thresholds: aThresholdArray)
		  exemptsSharedPools: aBoolean;
		  yourself
]

{ #category : 'rule creation' }
MtMeteorScorer class >> methodRule: aSymbol selectors: anArray thresholds: aThresholdArray [
	^ MtMeteorScoreRule
		  name: aSymbol
		  unit: #method
		  valueSelectors: anArray
		  thresholds: aThresholdArray
]

{ #category : 'instance creation' }
MtMeteorScorer class >> classScorerOf: aClass [
	^ self classScorerOf: aClass in: aClass instanceSide package
]

{ #category : 'instance creation' }
MtMeteorScorer class >> classScorerOf: aClass in: aPackage [
	"Answer a class scorer for aClass (a metaclass is replaced by its instance side) as collected within aPackage. When aPackage only extends aClass, its extension part is scored. Signal an error when aPackage neither defines nor extends aClass."

	| class |
	class := aClass instanceSide.
	(class package = aPackage or: [ aPackage extendsClass: class ]) ifFalse: [
		^ self error: ('{1} neither defines nor extends {2}' format: { aPackage name. class name }) ].
	^ MtMeteorClassScorer
		  on: (MtMetricsCollector new resultsForClass: class in: aPackage)
		  in: aPackage
]

{ #category : 'instance creation' }
MtMeteorScorer class >> collector: aCollector [
	^ self new
		  setCollector: aCollector;
		  yourself
]

{ #category : 'instance creation' }
MtMeteorScorer class >> packageNameMatches: aPattern [
	^ self collector: (MtMetricsCollector packageNameMatches: aPattern)
]

{ #category : 'instance creation' }
MtMeteorScorer class >> packages: aCollectionOfPackages [
	^ self collector: (MtMetricsCollector new
			   collectPackages: aCollectionOfPackages;
			   yourself)
]

{ #category : 'private' }
MtMeteorScorer >> classScorerFor: aClassResults in: aPackage [
	^ (MtMeteorClassScorer on: aClassResults in: aPackage)
		  rules: self rules;
		  exclusion: self exclusion;
		  yourself
]

{ #category : 'accessing' }
MtMeteorScorer >> classScorers [
	^ classScorers ifNil: [
		  classScorers := (self collector packageResults flatCollect: [ :packageResults |
			                   packageResults children collect: [ :each |
				                   self classScorerFor: each in: packageResults subject ] ]) asArray ]
]

{ #category : 'accessing' }
MtMeteorScorer >> collector [
	^ collector
]

{ #category : 'accessing' }
MtMeteorScorer >> exclusion [
	^ exclusion ifNil: [ exclusion := MtMeteorScoreExclusion new ]
]

{ #category : 'accessing' }
MtMeteorScorer >> exclusion: aScoreExclusion [
	exclusion := aScoreExclusion.
	self resetClassScorers
]

{ #category : 'accessing' }
MtMeteorScorer >> shouldExcludeExtensions: aBoolean [
	self exclusion shouldExcludeExtensions: aBoolean.
	self resetClassScorers
]

{ #category : 'accessing' }
MtMeteorScorer >> shouldExcludeTestRelatedClasses: aBoolean [
	self exclusion shouldExcludeTestRelatedClasses: aBoolean.
	self resetClassScorers
]

{ #category : 'accessing' }
MtMeteorScorer >> ffiTypeRoots: aCollectionOfClasses [
	self exclusion ffiTypeRoots: aCollectionOfClasses.
	self resetClassScorers
]

{ #category : 'private' }
MtMeteorScorer >> resetClassScorers [
	classScorers := nil
]

{ #category : 'accessing' }
MtMeteorScorer >> rules [
	^ rules ifNil: [ rules := self class defaultRules ]
]

{ #category : 'accessing' }
MtMeteorScorer >> rules: aCollectionOfRules [
	rules := aCollectionOfRules.
	self resetClassScorers
]

{ #category : 'initialization' }
MtMeteorScorer >> setCollector: aCollector [
	collector := aCollector
]
