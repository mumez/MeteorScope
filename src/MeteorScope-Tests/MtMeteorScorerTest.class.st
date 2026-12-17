"
I verify MtMeteorScorer, which scores every class of a group of packages through MtMetricsCollector: the instance creation messages (#packageNameMatches:, #packages:, #collector:, #classScorerOf:, #classScorerOf:in:), the order and contents of #classScorers (one MtMeteorClassScorer per class result, including excluded classes and the extension parts of extended classes, which are scored by default and excluded when the exclusion policy excludes extensions), the rules and exclusion policy it hands to its class scorers, the exclusion of test-related classes by default, the cache reset by #rules:, #exclusion:, #shouldExcludeExtensions:, #shouldExcludeTestRelatedClasses: and #ffiTypeRoots:, the rejection of a package that neither defines nor extends the class by #classScorerOf:in:, the default rules and the rule factories.

The package-level tests score MeteorScope-Tests-PackageFixture, which defines MtPackageMetricsFixtureA and MtPackageMetricsFixtureB and only extends MtPackageMetricsFixtureExtensionTargetA (with a 4-argument method, low risk on numberOfArguments) and MtPackageMetricsFixtureExtensionTargetB. These fixture packages are test packages, so the tests that look at scores or exclusion reasons use #fixtureScorer, #exclusion or #classScorerOf:in:, which set shouldExcludeTestRelatedClasses: false.
"
Class {
	#name : 'MtMeteorScorerTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScorerTest >> fixturePackage [
	^ MtPackageMetricsFixtureA package
]

{ #category : 'private' }
MtMeteorScorerTest >> exclusion [
	^ MtMeteorScoreExclusion new
		  shouldExcludeTestRelatedClasses: false;
		  yourself
]

{ #category : 'private' }
MtMeteorScorerTest >> classScorerOf: aClass in: aPackage [
	^ (MtMeteorScorer classScorerOf: aClass in: aPackage)
		  exclusion: self exclusion;
		  yourself
]

{ #category : 'private' }
MtMeteorScorerTest >> fixtureScorer [
	^ (MtMeteorScorer packageNameMatches: 'MeteorScope-Tests-PackageFixture')
		  shouldExcludeTestRelatedClasses: false;
		  yourself
]

{ #category : 'private' }
MtMeteorScorerTest >> subjectNamesOf: aScorer [
	^ (aScorer classScorers collect: [ :each | each subject name ]) asArray
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorersFollowCollectorOrder [
	| scorer |
	scorer := self fixtureScorer.
	self
		assert: (self subjectNamesOf: scorer)
		equals: #( #MtPackageMetricsFixtureA #MtPackageMetricsFixtureB
			   #MtPackageMetricsFixtureExtensionTargetA #MtPackageMetricsFixtureExtensionTargetB ).
	self assert: (scorer classScorers allSatisfy: [ :each | each class = MtMeteorClassScorer ]).
	self assert: (scorer classScorers allSatisfy: [ :each | each package == self fixturePackage ])
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorersOverSeveralPackagesAreSortedByPackage [
	| scorer packageNames |
	scorer := MtMeteorScorer packages: { self fixturePackage. MtMeteorScoreFixture package }.
	packageNames := (scorer classScorers collect: [ :each | each package name ]) asArray.
	self assert: packageNames first equals: 'MeteorScope-Tests'.
	self assert: packageNames last equals: 'MeteorScope-Tests-PackageFixture'.
	self assert: (scorer classScorers anySatisfy: [ :each | each subject == MtMeteorScoreFixture ])
]

{ #category : 'tests' }
MtMeteorScorerTest >> testExtendedClassesAreScored [
	"The extension part of MtPackageMetricsFixtureExtensionTargetA has a 4-argument method; that of MtPackageMetricsFixtureExtensionTargetB has nothing to penalize."

	| scorers targetA targetB |
	scorers := self fixtureScorer classScorers.
	scorers do: [ :each | self deny: each isExcludedFromScore description: each subject name ].
	(scorers first: 2) do: [ :each | self deny: each isExtension ].
	(scorers last: 2) do: [ :each | self assert: each isExtension ].
	targetA := scorers third.
	self assert: targetA breakdown keys asArray equals: #( #numberOfArguments ).
	self assert: targetA score equals: 1.
	self assert: targetA targetMethods size equals: 1.
	targetB := scorers fourth.
	self assert: targetB score equals: 0.
	self assert: targetB targetMethods isEmpty description: 'its only method is literal-only'
]

{ #category : 'tests' }
MtMeteorScorerTest >> testExtendedClassesAreExcludedWhenShouldExcludeExtensions [
	| scorer scorers |
	scorer := self fixtureScorer.
	scorer exclusion: (self exclusion
			 shouldExcludeExtensions: true;
			 yourself).
	scorers := scorer classScorers.
	(scorers first: 2) do: [ :each |
		self deny: each isExcludedFromScore description: each subject name ].
	(scorers last: 2) do: [ :each |
		self assert: each exclusionReasons equals: #( #extension ).
		self assert: each score equals: 0.
		self assert: each breakdown isEmpty.
		self assert: each targetMethods isEmpty ]
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorerOfIn [
	| meteor |
	meteor := self classScorerOf: MtPackageMetricsFixtureExtensionTargetA in: self fixturePackage.
	self assert: meteor class equals: MtMeteorClassScorer.
	self assert: meteor subject identicalTo: MtPackageMetricsFixtureExtensionTargetA.
	self assert: meteor package identicalTo: self fixturePackage.
	self assert: meteor isExtension.
	self
		assert: (meteor results children collect: [ :each | each subject ]) asArray
		equals: {
				(MtPackageMetricsFixtureExtensionTargetA >> #argsExtension:b:c:d:).
				(MtPackageMetricsFixtureExtensionTargetA >> #instanceSideExtension).
				(MtPackageMetricsFixtureExtensionTargetA class >> #classSideExtension) }.
	self assert: meteor score equals: 1
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorerOfInRejectsUnrelatedPackage [
	self
		should: [ MtMeteorScorer classScorerOf: MtMeteorScoreFixture in: self fixturePackage ]
		raise: Error
]

{ #category : 'tests' }
MtMeteorScorerTest >> testShouldExcludeExtensions [
	| scorer before |
	scorer := self fixtureScorer.
	before := scorer classScorers.
	scorer shouldExcludeExtensions: true.
	self assert: scorer exclusion shouldExcludeExtensions.
	self deny: scorer classScorers identicalTo: before.
	(scorer classScorers last: 2) do: [ :each |
		self assert: each exclusionReasons equals: #( #extension ) ]
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorerOfInNormalizesMetaclass [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtPackageMetricsFixtureExtensionTargetA class in: self fixturePackage.
	self assert: meteor subject identicalTo: MtPackageMetricsFixtureExtensionTargetA.
	self assert: meteor results children size equals: 3
]

{ #category : 'tests' }
MtMeteorScorerTest >> testScoresInPackageMatchClassScorerOfIn [
	| inPackage alone |
	inPackage := self fixtureScorer classScorers detect: [ :each |
		             each subject == MtPackageMetricsFixtureExtensionTargetA ].
	alone := self classScorerOf: MtPackageMetricsFixtureExtensionTargetA in: self fixturePackage.
	self assert: inPackage score equals: alone score.
	self assert: inPackage targetMethods asArray equals: alone targetMethods asArray
]

{ #category : 'tests' }
MtMeteorScorerTest >> testScoresInPackageMatchClassScorerOf [
	| inPackage alone |
	inPackage := ((MtMeteorScorer packages: { MtMeteorScoreFixture package })
		              shouldExcludeTestRelatedClasses: false;
		              classScorers) detect: [ :each | each subject == MtMeteorScoreFixture ].
	alone := self classScorerOf: MtMeteorScoreFixture in: MtMeteorScoreFixture package.
	self assert: inPackage score equals: alone score.
	self assert: inPackage targetMethods asArray equals: alone targetMethods asArray
]

{ #category : 'tests' }
MtMeteorScorerTest >> testPackages [
	self
		assert: (self subjectNamesOf: (MtMeteorScorer packages: { self fixturePackage }))
		equals: (self subjectNamesOf: self fixtureScorer)
]

{ #category : 'tests' }
MtMeteorScorerTest >> testCollectorIsReused [
	| collector scorer |
	collector := MtMetricsCollector packageNameMatches: 'MeteorScope-Tests-PackageFixture'.
	scorer := MtMeteorScorer collector: collector.
	self assert: scorer collector identicalTo: collector.
	scorer classScorers with: collector allClassResults do: [ :classScorer :results |
		self assert: classScorer results identicalTo: results ]
]

{ #category : 'tests' }
MtMeteorScorerTest >> testPackageNameMatchesNothing [
	self assert: (MtMeteorScorer packageNameMatches: 'MtNoSuchPackageZZZ*') classScorers isEmpty
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorersAreCached [
	| scorer |
	scorer := self fixtureScorer.
	self assert: scorer classScorers identicalTo: scorer classScorers
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorersShareRulesAndExclusion [
	| scorer |
	scorer := self fixtureScorer.
	self assert: (scorer classScorers allSatisfy: [ :each |
			 each rules == scorer rules and: [ each exclusion == scorer exclusion ] ])
]

{ #category : 'tests' }
MtMeteorScorerTest >> testRulesResetClassScorers [
	| scorer before rules |
	scorer := self fixtureScorer.
	before := scorer classScorers.
	rules := { MtMeteorScorer classRule: #numberOfVariables selectors: #( #numberOfVariables ) thresholds: #( 5 8 12 ) }.
	scorer rules: rules.
	self deny: scorer classScorers identicalTo: before.
	self assert: (scorer classScorers allSatisfy: [ :each | each rules == rules ])
]

{ #category : 'tests' }
MtMeteorScorerTest >> testExclusionResetsClassScorers [
	| scorer before exclusion |
	scorer := self fixtureScorer.
	before := scorer classScorers.
	exclusion := MtMeteorScoreExclusion new.
	scorer exclusion: exclusion.
	self assert: scorer exclusion identicalTo: exclusion.
	self deny: scorer classScorers identicalTo: before.
	self assert: (scorer classScorers allSatisfy: [ :each | each exclusion == exclusion ])
]

{ #category : 'tests' }
MtMeteorScorerTest >> testFFITypeRoots [
	| scorer before ffiType |
	scorer := MtMeteorScorer packages: { MtScoreExclusionFixtureFFIType package }.
	scorer shouldExcludeTestRelatedClasses: false.
	before := scorer classScorers.
	scorer ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot }.
	self assert: scorer exclusion ffiTypeRoots asArray equals: { MtScoreExclusionFixtureFFIRoot }.
	self deny: scorer classScorers identicalTo: before.
	ffiType := scorer classScorers detect: [ :each | each subject == MtScoreExclusionFixtureFFIType ].
	self assert: ffiType exclusionReasons equals: #( #ffiType )
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorerOf [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtPackageMetricsFixtureA.
	self assert: meteor class equals: MtMeteorClassScorer.
	self assert: meteor subject identicalTo: MtPackageMetricsFixtureA.
	self assert: meteor package identicalTo: self fixturePackage.
	self assert: meteor results children size equals: 3
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassScorerOfMetaclass [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtPackageMetricsFixtureA class.
	self assert: meteor subject identicalTo: MtPackageMetricsFixtureA.
	self assert: meteor results children size equals: 3
]

{ #category : 'tests' }
MtMeteorScorerTest >> testDefaultRules [
	| rules |
	rules := MtMeteorScorer defaultRules.
	self
		assert: (rules collect: [ :each | each name ]) asArray
		equals: #( #totalMethods #numberOfVariables #classSideState #depthInProject #linesOfCode #numberOfArguments #numberOfTemporaryVariables #nestingDepth #numberOfIfTrueIfFalse #numInheritedVariables ).
	self
		assert: (rules collect: [ :each | each thresholds ]) asArray
		equals: #( #( 25 40 90 ) #( 5 8 12 ) #( 3 6 10 ) #( 4 5 7 ) #( 20 25 50 ) #( 4 5 7 ) #( 5 7 10 ) #( 3 4 6 ) #( 3 4 6 ) #( 3 5 8 ) ).
	self assert: (rules allSatisfy: [ :each | each weight = 1.0 ]).
	self assert: ((rules select: [ :each | each isClassRule ]) collect: [ :each | each name ]) asArray equals: #( #totalMethods #numberOfVariables #classSideState #depthInProject ).
	self assert: ((rules select: [ :each | each exemptsSharedPools ]) collect: [ :each | each name ]) asArray equals: #( #classSideState )
]

{ #category : 'tests' }
MtMeteorScorerTest >> testClassRuleFactories [
	| plain exempt |
	plain := MtMeteorScorer classRule: #numberOfVariables selectors: #( #numberOfVariables ) thresholds: #( 5 8 12 ).
	self assert: plain isClassRule.
	self assert: plain thresholds equals: #( 5 8 12 ).
	self deny: plain exemptsSharedPools.
	exempt := MtMeteorScorer
		          classRule: #classSideState
		          selectors: #( #numberOfClassVariables )
		          thresholds: #( 3 6 10 )
		          exemptsSharedPools: true.
	self assert: exempt isClassRule.
	self assert: exempt exemptsSharedPools.
	self assert: (MtMeteorScorer methodRule: #nestingDepth selectors: #( #nestingDepth ) thresholds: #( 3 4 6 )) isMethodRule
]

{ #category : 'tests' }
MtMeteorScorerTest >> testShouldExcludeTestRelatedClasses [
	| scorer before |
	scorer := MtMeteorScorer packageNameMatches: 'MeteorScope-Tests-PackageFixture'.
	self assert: scorer exclusion shouldExcludeTestRelatedClasses.
	before := scorer classScorers.
	before do: [ :each | self assert: each exclusionReasons equals: #( #testRelated ) ].
	scorer shouldExcludeTestRelatedClasses: false.
	self deny: scorer exclusion shouldExcludeTestRelatedClasses.
	self deny: scorer classScorers identicalTo: before.
	scorer classScorers do: [ :each | self deny: each isExcludedFromScore description: each subject name ]
]
