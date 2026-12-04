"
I verify MtMeteorScore against dedicated fixtures with known breakdowns: class items (numberOfVariables, classSideState, depthInProject, totalMethods), method items aggregated over the instance and class sides (worst method plus capped spread), exclusion of primitive and trait-provided methods, the SharedPool exemption from classSideState, exclusion of traits and FFI type classes, metaclass normalization, the default rules, and rule weights.
"
Class {
	#name : 'MtMeteorScoreTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtMeteorScoreTest >> testCleanClassScoresZero [
	| meteor |
	meteor := MtMeteorScore on: MtClassMetricsFixtureEmpty.
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self deny: meteor isExcludedFromScore
]

{ #category : 'tests' }
MtMeteorScoreTest >> testScore [
	self assert: (MtMeteorScore on: MtMeteorScoreFixture) score equals: 16
]

{ #category : 'tests' }
MtMeteorScoreTest >> testBreakdownItems [
	self
		assert: (MtMeteorScore on: MtMeteorScoreFixture) breakdown keys asSet
		equals: #( #numberOfVariables #classSideState #numberOfArguments #nestingDepth ) asSet
]

{ #category : 'tests' }
MtMeteorScoreTest >> testBreakdownClassItem [
	| entry |
	entry := (MtMeteorScore on: MtMeteorScoreFixture) breakdown at: #numberOfVariables.
	self assert: (entry at: #unit) equals: #class.
	self assert: (entry at: #value) equals: 5.
	self assert: (entry at: #grade) equals: #a.
	self assert: (entry at: #points) equals: 1.
	self assert: (entry at: #weight) equals: 1.0
]

{ #category : 'tests' }
MtMeteorScoreTest >> testBreakdownMethodItemWithOverflowAndSpread [
	"The 14-argument method is the worst (grade c plus one doubling = 12); the instance-side 5-argument and the class-side 7-argument methods add 0.5 each; the 4-argument method is only grade a and adds nothing."

	| entry |
	entry := (MtMeteorScore on: MtMeteorScoreFixture) breakdown at: #numberOfArguments.
	self assert: (entry at: #unit) equals: #method.
	self assert: (entry at: #value) equals: 14.
	self assert: (entry at: #grade) equals: #c.
	self assert: (entry at: #points) equals: 13.
	self assert: (entry at: #worstSelector) equals: #args14:b:c:d:e:f:g:h:i:j:k:l:m:n:.
	self assert: (entry at: #worstSide) equals: #instance.
	self assert: (entry at: #othersAtLeastB) equals: 2
]

{ #category : 'tests' }
MtMeteorScoreTest >> testBreakdownWorstMethodOnClassSide [
	"The class-side method is the only scored nesting; the primitive method, six levels deep, is ignored."

	| entry |
	entry := (MtMeteorScore on: MtMeteorScoreFixture) breakdown at: #nestingDepth.
	self assert: (entry at: #value) equals: 3.
	self assert: (entry at: #grade) equals: #a.
	self assert: (entry at: #points) equals: 1.
	self assert: (entry at: #worstSelector) equals: #classNestedThreeLevels:.
	self assert: (entry at: #worstSide) equals: #class.
	self assert: (entry at: #othersAtLeastB) equals: 0
]

{ #category : 'tests' }
MtMeteorScoreTest >> testTargetMethods [
	"Both sides, instance side first, each sorted by selector; the primitive method is left out."

	self
		assert: ((MtMeteorScore on: MtMeteorScoreFixture) targetMethods collect: [ :each | each selector ]) asArray
		equals: #( #args14:b:c:d:e:f:g:h:i:j:k:l:m:n: #args4:b:c:d: #args5:b:c:d:e: #classArgs7:b:c:d:e:f:g: #classNestedThreeLevels: )
]

{ #category : 'tests' }
MtMeteorScoreTest >> testTraitMethodsAreNotScored [
	| meteor |
	meteor := MtMeteorScore on: MtMeteorScoreFixtureTraitUser.
	self assert: (meteor targetMethods collect: [ :each | each selector ]) asArray equals: #( #ownMethod ).
	self deny: (meteor breakdown includesKey: #nestingDepth)
]

{ #category : 'tests' }
MtMeteorScoreTest >> testMethodsOfOtherPackagesAreNotScored [
	"MtPackageMetricsFixtureExtensionTargetA (MeteorScope-Tests) only has extension methods from MeteorScope-Tests-PackageFixture."

	self assert: (MtMeteorScore on: MtPackageMetricsFixtureExtensionTargetA) targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorScoreTest >> testSpreadIsCappedAndTotalMethodsGraded [
	| meteor arguments |
	meteor := MtMeteorScore on: MtMeteorScoreFixtureSpread.
	arguments := meteor breakdown at: #numberOfArguments.
	self assert: (arguments at: #points) equals: 12.
	self assert: (arguments at: #othersAtLeastB) equals: 29.
	self assert: (arguments at: #worstSelector) equals: #spread01:b:c:d:e:.
	self assert: ((meteor breakdown at: #totalMethods) at: #value) equals: 30.
	self assert: ((meteor breakdown at: #totalMethods) at: #points) equals: 1.
	self assert: meteor score equals: 13
]

{ #category : 'tests' }
MtMeteorScoreTest >> testDepthInProject [
	| meteor entry |
	meteor := MtMeteorScore on: MtMeteorScoreFixtureDepth4.
	entry := meteor breakdown at: #depthInProject.
	self assert: (entry at: #value) equals: 4.
	self assert: (entry at: #grade) equals: #a.
	self assert: meteor score equals: 1.
	self assert: (MtMeteorScore on: MtMeteorScoreFixtureDepth3) score equals: 0
]

{ #category : 'tests' }
MtMeteorScoreTest >> testSharedPoolIsExemptFromClassSideState [
	| meteor |
	meteor := MtMeteorScore on: MtMeteorScoreFixtureSharedPool.
	self deny: meteor isExcludedFromScore.
	self deny: (meteor breakdown includesKey: #classSideState).
	self assert: meteor score equals: 0.
	self assert: (((MtMeteorScore on: MtMeteorScoreFixture) breakdown at: #classSideState) at: #value) equals: 3
]

{ #category : 'tests' }
MtMeteorScoreTest >> testTraitIsExcluded [
	| meteor |
	meteor := MtMeteorScore on: MtMeteorScoreFixtureTrait.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #trait ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self assert: meteor targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorScoreTest >> testFFITypeIsExcluded [
	| meteor |
	meteor := (MtMeteorScore on: MtScoreExclusionFixtureFFIType)
		          ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot };
		          yourself.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #ffiType ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty
]

{ #category : 'tests' }
MtMeteorScoreTest >> testNotExcluded [
	| meteor |
	meteor := MtMeteorScore on: MtMeteorScoreFixture.
	self deny: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons isEmpty
]

{ #category : 'tests' }
MtMeteorScoreTest >> testMetaclassIsNormalizedToInstanceSide [
	| meteor |
	meteor := MtMeteorScore on: MtMeteorScoreFixture class.
	self assert: meteor subject equals: MtMeteorScoreFixture.
	self assert: meteor score equals: 16
]

{ #category : 'tests' }
MtMeteorScoreTest >> testDefaultRules [
	| rules |
	rules := MtMeteorScore defaultRules.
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
MtMeteorScoreTest >> testRuleWeight [
	| meteor |
	meteor := MtMeteorScore on: MtMeteorScoreFixture.
	(meteor rules detect: [ :each | each name = #numberOfArguments ]) weight: 2.0.
	self assert: ((meteor breakdown at: #numberOfArguments) at: #points) equals: 26.
	self assert: meteor score equals: 29
]
