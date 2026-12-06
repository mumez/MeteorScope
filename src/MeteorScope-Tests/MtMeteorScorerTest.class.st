"
I verify MtMeteorScorer against dedicated fixtures with known breakdowns (the entry classes and their readers): class items (numberOfVariables, classSideState, depthInProject, totalMethods), method items aggregated over the instance and class sides (worst method plus capped spread), exclusion of primitive and trait-provided methods, the SharedPool exemption from classSideState, exclusion of traits and FFI type classes, metaclass normalization, the default rules and rule factories, and rule weights.
"
Class {
	#name : 'MtMeteorScorerTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtMeteorScorerTest >> testCleanClassScoresZero [
	| meteor |
	meteor := MtMeteorScorer on: MtClassMetricsFixtureEmpty.
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self deny: meteor isExcludedFromScore
]

{ #category : 'tests' }
MtMeteorScorerTest >> testScore [
	self assert: (MtMeteorScorer on: MtMeteorScoreFixture) score equals: 16
]

{ #category : 'tests' }
MtMeteorScorerTest >> testBreakdownItems [
	self
		assert: (MtMeteorScorer on: MtMeteorScoreFixture) breakdown keys asSet
		equals: #( #numberOfVariables #classSideState #numberOfArguments #nestingDepth ) asSet
]

{ #category : 'tests' }
MtMeteorScorerTest >> testBreakdownClassItem [
	| entry |
	entry := (MtMeteorScorer on: MtMeteorScoreFixture) breakdown at: #numberOfVariables.
	self assert: entry unit equals: #class.
	self assert: entry value equals: 5.
	self assert: entry riskGrade equals: #low.
	self assert: entry points equals: 1.
	self assert: entry weight equals: 1.0
]

{ #category : 'tests' }
MtMeteorScorerTest >> testBreakdownMethodItemWithOverflowAndSpread [
	"The 14-argument method is the worst (high risk plus one doubling = 12); the instance-side 5-argument and the class-side 7-argument methods add 0.5 each; the 4-argument method is only low risk and adds nothing."

	| entry |
	entry := (MtMeteorScorer on: MtMeteorScoreFixture) breakdown at: #numberOfArguments.
	self assert: entry unit equals: #method.
	self assert: entry value equals: 14.
	self assert: entry riskGrade equals: #high.
	self assert: entry points equals: 13.
	self assert: entry worstSelector equals: #args14:b:c:d:e:f:g:h:i:j:k:l:m:n:.
	self assert: entry worstSide equals: #instance.
	self assert: entry otherMiddleOrHighRiskMethodsCount equals: 2
]

{ #category : 'tests' }
MtMeteorScorerTest >> testBreakdownWorstMethodOnClassSide [
	"The class-side method is the only scored nesting; the primitive method, six levels deep, is ignored."

	| entry |
	entry := (MtMeteorScorer on: MtMeteorScoreFixture) breakdown at: #nestingDepth.
	self assert: entry value equals: 3.
	self assert: entry riskGrade equals: #low.
	self assert: entry points equals: 1.
	self assert: entry worstSelector equals: #classNestedThreeLevels:.
	self assert: entry worstSide equals: #class.
	self assert: entry otherMiddleOrHighRiskMethodsCount equals: 0
]

{ #category : 'tests' }
MtMeteorScorerTest >> testTargetMethods [
	"Both sides, instance side first, each sorted by selector; the primitive method is left out."

	self
		assert: ((MtMeteorScorer on: MtMeteorScoreFixture) targetMethods collect: [ :each | each selector ]) asArray
		equals: #( #args14:b:c:d:e:f:g:h:i:j:k:l:m:n: #args4:b:c:d: #args5:b:c:d:e: #classArgs7:b:c:d:e:f:g: #classNestedThreeLevels: )
]

{ #category : 'tests' }
MtMeteorScorerTest >> testTraitMethodsAreNotScored [
	| meteor |
	meteor := MtMeteorScorer on: MtMeteorScoreFixtureTraitUser.
	self assert: (meteor targetMethods collect: [ :each | each selector ]) asArray equals: #( #ownMethod ).
	self deny: (meteor breakdown includesKey: #nestingDepth)
]

{ #category : 'tests' }
MtMeteorScorerTest >> testTotalMethodsLeavesOutTraitMethods [
	"The TraitedClass methods installed on the class side come from a trait, so only #ownMethod and nothing on the class side count."

	| meteor rule |
	meteor := MtMeteorScorer on: MtMeteorScoreFixtureTraitUser.
	rule := meteor rules detect: [ :each | each name = #totalMethods ].
	self assert: (rule valueIn: meteor classMetrics) equals: 1
]

{ #category : 'tests' }
MtMeteorScorerTest >> testMethodsOfOtherPackagesAreNotScored [
	"MtPackageMetricsFixtureExtensionTargetA (MeteorScope-Tests) only has extension methods from MeteorScope-Tests-PackageFixture."

	self assert: (MtMeteorScorer on: MtPackageMetricsFixtureExtensionTargetA) targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorScorerTest >> testSpreadIsCappedAndTotalMethodsGraded [
	| meteor arguments |
	meteor := MtMeteorScorer on: MtMeteorScoreFixtureSpread.
	arguments := meteor breakdown at: #numberOfArguments.
	self assert: arguments points equals: 12.
	self assert: arguments otherMiddleOrHighRiskMethodsCount equals: 29.
	self assert: arguments worstSelector equals: #spread01:b:c:d:e:.
	self assert: (meteor breakdown at: #totalMethods) value equals: 30.
	self assert: (meteor breakdown at: #totalMethods) points equals: 1.
	self assert: meteor score equals: 13
]

{ #category : 'tests' }
MtMeteorScorerTest >> testDepthInProject [
	| meteor entry |
	meteor := MtMeteorScorer on: MtMeteorScoreFixtureDepth4.
	entry := meteor breakdown at: #depthInProject.
	self assert: entry value equals: 4.
	self assert: entry riskGrade equals: #low.
	self assert: meteor score equals: 1.
	self assert: (MtMeteorScorer on: MtMeteorScoreFixtureDepth3) score equals: 0
]

{ #category : 'tests' }
MtMeteorScorerTest >> testSharedPoolIsExemptFromClassSideState [
	| meteor |
	meteor := MtMeteorScorer on: MtMeteorScoreFixtureSharedPool.
	self deny: meteor isExcludedFromScore.
	self deny: (meteor breakdown includesKey: #classSideState).
	self assert: meteor score equals: 0.
	self assert: ((MtMeteorScorer on: MtMeteorScoreFixture) breakdown at: #classSideState) value equals: 3
]

{ #category : 'tests' }
MtMeteorScorerTest >> testTraitIsExcluded [
	| meteor |
	meteor := MtMeteorScorer on: MtMeteorScoreFixtureTrait.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #trait ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self assert: meteor targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorScorerTest >> testFFITypeIsExcluded [
	| meteor |
	meteor := (MtMeteorScorer on: MtScoreExclusionFixtureFFIType)
		          ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot };
		          yourself.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #ffiType ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty
]

{ #category : 'tests' }
MtMeteorScorerTest >> testNotExcluded [
	| meteor |
	meteor := MtMeteorScorer on: MtMeteorScoreFixture.
	self deny: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons isEmpty
]

{ #category : 'tests' }
MtMeteorScorerTest >> testMetaclassIsNormalizedToInstanceSide [
	| meteor |
	meteor := MtMeteorScorer on: MtMeteorScoreFixture class.
	self assert: meteor subject equals: MtMeteorScoreFixture.
	self assert: meteor score equals: 16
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
		equals: #( #( 30 50 100 ) #( 5 8 12 ) #( 3 6 10 ) #( 4 5 7 ) #( 20 25 50 ) #( 4 5 7 ) #( 5 7 10 ) #( 3 4 6 ) #( 3 4 6 ) #( 3 5 8 ) ).
	self assert: (rules allSatisfy: [ :each | each weight = 1.0 ]).
	self assert: ((rules select: [ :each | each isClassRule ]) collect: [ :each | each name ]) asArray equals: #( #totalMethods #numberOfVariables #classSideState #depthInProject ).
	self assert: ((rules select: [ :each | each exemptsSharedPools ]) collect: [ :each | each name ]) asArray equals: #( #classSideState )
]

{ #category : 'tests' }
MtMeteorScorerTest >> testRuleWeight [
	| meteor |
	meteor := MtMeteorScorer on: MtMeteorScoreFixture.
	(meteor rules detect: [ :each | each name = #numberOfArguments ]) weight: 2.0.
	self assert: (meteor breakdown at: #numberOfArguments) points equals: 26.
	self assert: meteor score equals: 29
]

{ #category : 'tests' }
MtMeteorScorerTest >> testBreakdownEntryClasses [
	| breakdown |
	breakdown := (MtMeteorScorer on: MtMeteorScoreFixture) breakdown.
	self assert: (breakdown at: #numberOfVariables) class equals: MtMeteorClassScoreEntry.
	self assert: (breakdown at: #numberOfVariables) ruleName equals: #numberOfVariables.
	self assert: (breakdown at: #numberOfArguments) class equals: MtMeteorMethodScoreEntry.
	self assert: (breakdown at: #numberOfArguments) ruleName equals: #numberOfArguments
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
