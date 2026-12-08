"
I verify MtMeteorClassScorer against dedicated fixtures with known breakdowns (the entry classes and their readers): class items (numberOfVariables, classSideState, depthInProject, totalMethods), method items aggregated over the instance and class sides (worst method plus capped spread), exclusion of primitive and trait-provided methods, the SharedPool exemption from classSideState, exclusion of traits, FFI type classes and classes the scored package only extends, metaclass normalization by MtMeteorScorer class >> #classScorerOf:, and rule weights. Most scorers come from MtMeteorScorer class >> #classScorerOf:, which scores a class within its own package.
"
Class {
	#name : 'MtMeteorClassScorerTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtMeteorClassScorerTest >> testCleanClassScoresZero [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtClassMetricsFixtureEmpty.
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self deny: meteor isExcludedFromScore
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testScore [
	self assert: (MtMeteorScorer classScorerOf: MtMeteorScoreFixture) score equals: 16
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testBreakdownItems [
	self
		assert: (MtMeteorScorer classScorerOf: MtMeteorScoreFixture) breakdown keys asSet
		equals: #( #numberOfVariables #classSideState #numberOfArguments #nestingDepth ) asSet
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testBreakdownClassItem [
	| entry |
	entry := (MtMeteorScorer classScorerOf: MtMeteorScoreFixture) breakdown at: #numberOfVariables.
	self assert: entry unit equals: #class.
	self assert: entry value equals: 5.
	self assert: entry riskGrade equals: #low.
	self assert: entry points equals: 1.
	self assert: entry weight equals: 1.0
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testBreakdownMethodItemWithOverflowAndSpread [
	"The 14-argument method is the worst (high risk plus one doubling = 12); the instance-side 5-argument and the class-side 7-argument methods add 0.5 each; the 4-argument method is only low risk and adds nothing."

	| entry |
	entry := (MtMeteorScorer classScorerOf: MtMeteorScoreFixture) breakdown at: #numberOfArguments.
	self assert: entry unit equals: #method.
	self assert: entry value equals: 14.
	self assert: entry riskGrade equals: #high.
	self assert: entry points equals: 13.
	self assert: entry worstSelector equals: #args14:b:c:d:e:f:g:h:i:j:k:l:m:n:.
	self assert: entry worstSide equals: #instance.
	self assert: entry otherMiddleOrHighRiskMethodsCount equals: 2
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testBreakdownWorstMethodOnClassSide [
	"The class-side method is the only scored nesting; the primitive method, six levels deep, is ignored."

	| entry |
	entry := (MtMeteorScorer classScorerOf: MtMeteorScoreFixture) breakdown at: #nestingDepth.
	self assert: entry value equals: 3.
	self assert: entry riskGrade equals: #low.
	self assert: entry points equals: 1.
	self assert: entry worstSelector equals: #classNestedThreeLevels:.
	self assert: entry worstSide equals: #class.
	self assert: entry otherMiddleOrHighRiskMethodsCount equals: 0
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTargetMethods [
	"Both sides, instance side first, each sorted by selector; the primitive method is left out."

	self
		assert: ((MtMeteorScorer classScorerOf: MtMeteorScoreFixture) targetMethods collect: [ :each | each selector ]) asArray
		equals: #( #args14:b:c:d:e:f:g:h:i:j:k:l:m:n: #args4:b:c:d: #args5:b:c:d:e: #classArgs7:b:c:d:e:f:g: #classNestedThreeLevels: )
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTraitMethodsAreNotScored [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixtureTraitUser.
	self assert: (meteor targetMethods collect: [ :each | each selector ]) asArray equals: #( #ownMethod ).
	self deny: (meteor breakdown includesKey: #nestingDepth)
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTotalMethodsLeavesOutTraitMethods [
	"The TraitedClass methods installed on the class side come from a trait, so only #ownMethod and nothing on the class side count."

	| meteor rule |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixtureTraitUser.
	rule := meteor rules detect: [ :each | each name = #totalMethods ].
	self assert: (rule valueIn: meteor results) equals: 1
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testMethodsOfOtherPackagesAreNotScored [
	"MtPackageMetricsFixtureExtensionTargetA (MeteorScope-Tests) only has extension methods from MeteorScope-Tests-PackageFixture."

	self assert: (MtMeteorScorer classScorerOf: MtPackageMetricsFixtureExtensionTargetA) targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testSpreadIsCappedAndTotalMethodsGraded [
	| meteor arguments |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixtureSpread.
	arguments := meteor breakdown at: #numberOfArguments.
	self assert: arguments points equals: 12.
	self assert: arguments otherMiddleOrHighRiskMethodsCount equals: 29.
	self assert: arguments worstSelector equals: #spread01:b:c:d:e:.
	self assert: (meteor breakdown at: #totalMethods) value equals: 30.
	self assert: (meteor breakdown at: #totalMethods) points equals: 1.
	self assert: meteor score equals: 13
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testDepthInProject [
	| meteor entry |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixtureDepth4.
	entry := meteor breakdown at: #depthInProject.
	self assert: entry value equals: 4.
	self assert: entry riskGrade equals: #low.
	self assert: meteor score equals: 1.
	self assert: (MtMeteorScorer classScorerOf: MtMeteorScoreFixtureDepth3) score equals: 0
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testSharedPoolIsExemptFromClassSideState [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixtureSharedPool.
	self deny: meteor isExcludedFromScore.
	self deny: (meteor breakdown includesKey: #classSideState).
	self assert: meteor score equals: 0.
	self assert: ((MtMeteorScorer classScorerOf: MtMeteorScoreFixture) breakdown at: #classSideState) value equals: 3
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTraitIsExcluded [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixtureTrait.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #trait ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self assert: meteor targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testFFITypeIsExcluded [
	| meteor |
	meteor := (MtMeteorScorer classScorerOf: MtScoreExclusionFixtureFFIType)
		          exclusion: (MtMeteorScoreExclusion new
				           ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot };
				           yourself);
		          yourself.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #ffiType ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testNotExcluded [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixture.
	self deny: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testMetaclassIsNormalizedToInstanceSide [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixture class.
	self assert: meteor subject equals: MtMeteorScoreFixture.
	self assert: meteor score equals: 16
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testRuleWeight [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixture.
	(meteor rules detect: [ :each | each name = #numberOfArguments ]) weight: 2.0.
	self assert: (meteor breakdown at: #numberOfArguments) points equals: 26.
	self assert: meteor score equals: 29
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testBreakdownEntryClasses [
	| breakdown |
	breakdown := (MtMeteorScorer classScorerOf: MtMeteorScoreFixture) breakdown.
	self assert: (breakdown at: #numberOfVariables) class equals: MtMeteorClassScoreEntry.
	self assert: (breakdown at: #numberOfVariables) ruleName equals: #numberOfVariables.
	self assert: (breakdown at: #numberOfArguments) class equals: MtMeteorMethodScoreEntry.
	self assert: (breakdown at: #numberOfArguments) ruleName equals: #numberOfArguments
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testSubjectAndPackage [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixture.
	self assert: meteor subject identicalTo: MtMeteorScoreFixture.
	self assert: meteor package identicalTo: MtMeteorScoreFixture package.
	self assert: meteor results type equals: #class.
	self assert: meteor results subject identicalTo: MtMeteorScoreFixture
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testExtendedClassIsExcluded [
	"MeteorScope-Tests-PackageFixture only extends MtPackageMetricsFixtureExtensionTargetA, which MeteorScope-Tests defines."

	| package meteor |
	package := MtPackageMetricsFixtureA package.
	meteor := MtMeteorClassScorer
		          on: (MtMetricsCollector new resultsForClass: MtPackageMetricsFixtureExtensionTargetA in: package)
		          in: package.
	self assert: meteor results children size equals: 2.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #extension ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self assert: meteor targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testDefaultRulesAndExclusion [
	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixture.
	self
		assert: (meteor rules collect: [ :each | each name ]) asArray
		equals: (MtMeteorScorer defaultRules collect: [ :each | each name ]) asArray.
	self assert: meteor exclusion class equals: MtMeteorScoreExclusion
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testRules [
	| meteor rules |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixture.
	rules := { MtMeteorScorer classRule: #numberOfVariables selectors: #( #numberOfVariables ) thresholds: #( 5 8 12 ) }.
	meteor rules: rules.
	self assert: meteor rules identicalTo: rules.
	self assert: meteor breakdown keys asArray equals: #( #numberOfVariables ).
	self assert: meteor score equals: 1
]
