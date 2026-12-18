"
I verify MtMeteorClassScorer against dedicated fixtures with known breakdowns (the entry classes and their readers): class items (numberOfVariables, classSideState, depthInProject, totalMethods), method items aggregated over the instance and class sides (worst method plus capped spread), exclusion of primitive and trait-provided methods, the SharedPool exemption from classSideState, exclusion of traits and FFI type classes (also when scored within another package), scoring of the extension part of classes the scored package only extends (method rules only, excluded as a whole when the exclusion policy excludes extensions), exclusion of test-related classes by the default exclusion policy, metaclass normalization by MtMeteorScorer class >> #classScorerOf:, and rule weights. Most scorers come from MtMeteorScorer class >> #classScorerOf:, which scores a class within its own package. The fixtures live in test packages, so #classScorerOf: and #extensionScorerOf: hand the scorers an exclusion policy with shouldExcludeTestRelatedClasses: false (#exclusion), and the tests that set their own policy start from #exclusion too.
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
	meteor := self classScorerOf: MtClassMetricsFixtureEmpty.
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self deny: meteor isExcludedFromScore
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testScore [
	self assert: (self classScorerOf: MtMeteorScoreFixture) score equals: 16
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testBreakdownItems [
	self
		assert: (self classScorerOf: MtMeteorScoreFixture) breakdown keys asSet
		equals: #( #numberOfVariables #classSideState #numberOfArguments #nestingDepth ) asSet
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testBreakdownClassItem [
	| entry |
	entry := (self classScorerOf: MtMeteorScoreFixture) breakdown at: #numberOfVariables.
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
	entry := (self classScorerOf: MtMeteorScoreFixture) breakdown at: #numberOfArguments.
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
	entry := (self classScorerOf: MtMeteorScoreFixture) breakdown at: #nestingDepth.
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
		assert: ((self classScorerOf: MtMeteorScoreFixture) targetMethods collect: [ :each | each selector ]) asArray
		equals: #( #args14:b:c:d:e:f:g:h:i:j:k:l:m:n: #args4:b:c:d: #args5:b:c:d:e: #classArgs7:b:c:d:e:f:g: #classNestedThreeLevels: )
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTraitMethodsAreNotScored [
	| meteor |
	meteor := self classScorerOf: MtMeteorScoreFixtureTraitUser.
	self assert: (meteor targetMethods collect: [ :each | each selector ]) asArray equals: #( #ownMethod ).
	self deny: (meteor breakdown includesKey: #nestingDepth)
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTotalMethodsLeavesOutTraitMethods [
	"The TraitedClass methods installed on the class side come from a trait, so only #ownMethod and nothing on the class side count."

	| meteor rule |
	meteor := self classScorerOf: MtMeteorScoreFixtureTraitUser.
	rule := meteor rules detect: [ :each | each name = #totalMethods ].
	self assert: (rule valueIn: meteor results) equals: 1
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testMethodsOfOtherPackagesAreNotScored [
	"MtPackageMetricsFixtureExtensionTargetA (MeteorScope-Tests) only has extension methods from MeteorScope-Tests-PackageFixture."

	self assert: (self classScorerOf: MtPackageMetricsFixtureExtensionTargetA) targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testSpreadIsCappedAndTotalMethodsGraded [
	| meteor arguments |
	meteor := self classScorerOf: MtMeteorScoreFixtureSpread.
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
	meteor := self classScorerOf: MtMeteorScoreFixtureDepth4.
	entry := meteor breakdown at: #depthInProject.
	self assert: entry value equals: 4.
	self assert: entry riskGrade equals: #low.
	self assert: meteor score equals: 1.
	self assert: (self classScorerOf: MtMeteorScoreFixtureDepth3) score equals: 0
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testSharedPoolIsExemptFromClassSideState [
	| meteor |
	meteor := self classScorerOf: MtMeteorScoreFixtureSharedPool.
	self deny: meteor isExcludedFromScore.
	self deny: (meteor breakdown includesKey: #classSideState).
	self assert: meteor score equals: 0.
	self assert: ((self classScorerOf: MtMeteorScoreFixture) breakdown at: #classSideState) value equals: 3
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTraitIsExcluded [
	| meteor |
	meteor := self classScorerOf: MtMeteorScoreFixtureTrait.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #trait ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self assert: meteor targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testFFITypeIsExcluded [
	| meteor |
	meteor := (self classScorerOf: MtScoreExclusionFixtureFFIType)
		          exclusion: (self exclusion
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
	meteor := self classScorerOf: MtMeteorScoreFixture.
	self deny: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testMetaclassIsNormalizedToInstanceSide [
	| meteor |
	meteor := self classScorerOf: MtMeteorScoreFixture class.
	self assert: meteor subject equals: MtMeteorScoreFixture.
	self assert: meteor score equals: 16
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testRuleWeight [
	| meteor |
	meteor := self classScorerOf: MtMeteorScoreFixture.
	(meteor rules detect: [ :each | each name = #numberOfArguments ]) weight: 2.0.
	self assert: (meteor breakdown at: #numberOfArguments) points equals: 26.
	self assert: meteor score equals: 29
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testBreakdownEntryClasses [
	| breakdown |
	breakdown := (self classScorerOf: MtMeteorScoreFixture) breakdown.
	self assert: (breakdown at: #numberOfVariables) class equals: MtMeteorClassScoreEntry.
	self assert: (breakdown at: #numberOfVariables) ruleName equals: #numberOfVariables.
	self assert: (breakdown at: #numberOfArguments) class equals: MtMeteorMethodScoreEntry.
	self assert: (breakdown at: #numberOfArguments) ruleName equals: #numberOfArguments
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testSubjectAndPackage [
	| meteor |
	meteor := self classScorerOf: MtMeteorScoreFixture.
	self assert: meteor subject identicalTo: MtMeteorScoreFixture.
	self assert: meteor package identicalTo: MtMeteorScoreFixture package.
	self assert: meteor results type equals: #class.
	self assert: meteor results subject identicalTo: MtMeteorScoreFixture
]

{ #category : 'private' }
MtMeteorClassScorerTest >> extensionScorerOf: aClass [
	"A scorer for aClass within MeteorScope-Tests-PackageFixture, which does not define it (and extends only the MtPackageMetricsFixtureExtensionTarget* classes)."

	| package |
	package := MtPackageMetricsFixtureA package.
	^ (MtMeteorClassScorer
		   on: (MtMetricsCollector new resultsForClass: aClass in: package)
		   in: package)
		  exclusion: self exclusion;
		  yourself
]

{ #category : 'private' }
MtMeteorClassScorerTest >> classScorerOf: aClass [
	"MtMeteorScorer class >> #classScorerOf: with an exclusion policy that scores test-related classes, since the fixtures live in test packages."

	^ (MtMeteorScorer classScorerOf: aClass)
		  exclusion: self exclusion;
		  yourself
]

{ #category : 'private' }
MtMeteorClassScorerTest >> exclusion [
	^ MtMeteorScoreExclusion new
		  shouldExcludeTestRelatedClasses: false;
		  yourself
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testExtensionIsScored [
	"MeteorScope-Tests-PackageFixture only extends MtPackageMetricsFixtureExtensionTargetA, which MeteorScope-Tests defines; its extension part is scored, not excluded."

	| meteor |
	meteor := self extensionScorerOf: MtPackageMetricsFixtureExtensionTargetA.
	self assert: meteor isExtension.
	self assert: meteor results children size equals: 3.
	self deny: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons isEmpty.
	self
		assert: (meteor targetMethods collect: [ :each | each selector ]) asArray
		equals: #( #argsExtension:b:c:d: )
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testExtensionBreakdown [
	"The extension part of MtPackageMetricsFixtureExtensionTargetA has a 4-argument method, its only penalized item."

	| meteor entry |
	meteor := self extensionScorerOf: MtPackageMetricsFixtureExtensionTargetA.
	self assert: meteor breakdown keys asArray equals: #( #numberOfArguments ).
	entry := meteor breakdown at: #numberOfArguments.
	self assert: entry class equals: MtMeteorMethodScoreEntry.
	self assert: entry value equals: 4.
	self assert: entry riskGrade equals: #low.
	self assert: entry worstSelector equals: #argsExtension:b:c:d:.
	self assert: meteor score equals: 1
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testExtensionIsExcludedWhenShouldExcludeExtensions [
	| meteor |
	meteor := (self extensionScorerOf: MtPackageMetricsFixtureExtensionTargetA)
		          exclusion: (self exclusion
				           shouldExcludeExtensions: true;
				           yourself);
		          yourself.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #extension ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self assert: meteor targetMethods isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testClassRulesAreNotAppliedToExtension [
	"MtPackageMetricsFixtureExtensionTargetA has an inheritanceDepth of 2, which the class rule below grades middle risk within its own package; that value describes the whole class, so the extension part is not graded on it."

	| rules own extension |
	rules := { (MtMeteorScorer classRule: #inheritanceDepth selectors: #( #inheritanceDepth ) thresholds: #( 1 2 3 )) }.
	own := (self classScorerOf: MtPackageMetricsFixtureExtensionTargetA)
		       rules: rules;
		       yourself.
	self deny: own isExtension.
	self assert: (own breakdown at: #inheritanceDepth) riskGrade equals: #middle.
	extension := (self extensionScorerOf: MtPackageMetricsFixtureExtensionTargetA)
		             rules: rules;
		             yourself.
	self assert: extension isExtension.
	self deny: extension isExcludedFromScore.
	self assert: extension breakdown isEmpty.
	self assert: extension score equals: 0
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testExtensionMethodsAreFilteredByMethodExclusionRules [
	"MtPackageMetricsFixtureExtensionTargetA's extension methods #instanceSideExtension and #classSideExtension are literal-only."

	| meteor |
	meteor := self extensionScorerOf: MtPackageMetricsFixtureExtensionTargetA.
	self assert: meteor results children size equals: 3.
	self assert: (meteor targetMethods collect: [ :each | each selector ]) asArray equals: #( #argsExtension:b:c:d: )
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTraitIsExcludedInAnotherPackage [
	| meteor |
	meteor := self extensionScorerOf: MtMeteorScoreFixtureTrait.
	self assert: meteor exclusionReasons equals: #( #trait ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testFFITypeIsExcludedInAnotherPackage [
	| meteor |
	meteor := (self extensionScorerOf: MtScoreExclusionFixtureFFIType)
		          exclusion: (self exclusion
				           ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot };
				           yourself);
		          yourself.
	self assert: meteor exclusionReasons equals: #( #ffiType ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty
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
	meteor := self classScorerOf: MtMeteorScoreFixture.
	rules := { MtMeteorScorer classRule: #numberOfVariables selectors: #( #numberOfVariables ) thresholds: #( 5 8 12 ) }.
	meteor rules: rules.
	self assert: meteor rules identicalTo: rules.
	self assert: meteor breakdown keys asArray equals: #( #numberOfVariables ).
	self assert: meteor score equals: 1
]

{ #category : 'tests' }
MtMeteorClassScorerTest >> testTestRelatedClassIsExcludedByDefault [
	"The fixtures live in MeteorScope-Tests, a test package, so the default exclusion policy leaves them out; the other tests score them through #exclusion."

	| meteor |
	meteor := MtMeteorScorer classScorerOf: MtMeteorScoreFixture.
	self assert: meteor isExcludedFromScore.
	self assert: meteor exclusionReasons equals: #( #testRelated ).
	self assert: meteor score equals: 0.
	self assert: meteor breakdown isEmpty.
	self assert: meteor targetMethods isEmpty
]
