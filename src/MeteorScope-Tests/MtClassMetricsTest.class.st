"
I verify that MtClassMetrics correctly counts the methods and instance variables defined directly on a class, counts class-side methods, class variables, and class instance variables, measures the instance side when given a metaclass, correctly reports inheritance depth across a known inheritance chain, and reports the depth within the class's own project (#depthInProject) for a chain rooted on a superclass from another project.
"
Class {
	#name : 'MtClassMetricsTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfMethodsWithVariables [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithVariables.
	self assert: metrics numberOfMethods equals: 2
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfVariablesWithVariables [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithVariables.
	self assert: metrics numberOfVariables equals: 3
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfMethodsWhenEmpty [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureEmpty.
	self assert: metrics numberOfMethods equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfVariablesWhenEmpty [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureEmpty.
	self assert: metrics numberOfVariables equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfClassMethods [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables.
	self assert: metrics numberOfClassMethods equals: 1
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfClassMethodsWhenEmpty [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureEmpty.
	self assert: metrics numberOfClassMethods equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfClassVariables [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables.
	self assert: metrics numberOfClassVariables equals: 3
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfClassVariablesWhenEmpty [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureEmpty.
	self assert: metrics numberOfClassVariables equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfClassInstanceVariables [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables.
	self assert: metrics numberOfClassInstanceVariables equals: 2
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfClassInstanceVariablesWhenEmpty [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureEmpty.
	self assert: metrics numberOfClassInstanceVariables equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testOnMetaclassMeasuresInstanceSide [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables class.
	self assert: metrics targetClass identicalTo: MtClassMetricsFixtureWithClassSideVariables.
	self assert: metrics numberOfMethods equals: 0.
	self assert: metrics numberOfClassMethods equals: 1
]

{ #category : 'tests' }
MtClassMetricsTest >> testInheritanceDepthAtChainRoot [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureInheritanceLevel1.
	self assert: metrics inheritanceDepth equals: 2
]

{ #category : 'tests' }
MtClassMetricsTest >> testInheritanceDepthOneLevelDeeper [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureInheritanceLevel2.
	self assert: metrics inheritanceDepth equals: 3
]

{ #category : 'tests' }
MtClassMetricsTest >> testInheritanceDepthTwoLevelsDeeper [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureInheritanceLevel3.
	self assert: metrics inheritanceDepth equals: 4
]

{ #category : 'tests' }
MtClassMetricsTest >> testDepthInProjectAtProjectRoot [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureProjectDepthRoot.
	self assert: metrics depthInProject equals: 0.
	self assert: metrics inheritanceDepth equals: 3
]

{ #category : 'tests' }
MtClassMetricsTest >> testDepthInProjectOneLevelDeeper [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureProjectDepthMiddle.
	self assert: metrics depthInProject equals: 1
]

{ #category : 'tests' }
MtClassMetricsTest >> testDepthInProjectTwoLevelsDeeper [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureProjectDepthLeaf.
	self assert: metrics depthInProject equals: 2
]

{ #category : 'tests' }
MtClassMetricsTest >> testDepthInProjectOnMetaclassMeasuresInstanceSide [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureProjectDepthLeaf class.
	self assert: metrics depthInProject equals: 2
]

{ #category : 'tests' }
MtClassMetricsTest >> testDepthInProjectStopsAtFirstDifferentProjectSuperclass [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureInheritanceLevel3.
	self assert: metrics depthInProject equals: 2
]

{ #category : 'private' }
MtClassMetricsTest >> unpackagedSubclassOf: aClass [
	"Answer an anonymous subclass of aClass whose #package answers nil."

	| anonymous |
	anonymous := aClass newAnonymousSubclass.
	anonymous class compile: 'package ^ nil'.
	^ anonymous
]

{ #category : 'tests' }
MtClassMetricsTest >> testDepthInProjectOfUnpackagedClassIsZero [
	| metrics |
	metrics := MtClassMetrics on: (self unpackagedSubclassOf: MtClassMetricsFixtureProjectDepthLeaf).
	self assert: metrics depthInProject equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testDepthInProjectStopsAtUnpackagedSuperclass [
	| unpackaged metrics |
	unpackaged := self unpackagedSubclassOf: MtClassMetricsFixtureProjectDepthLeaf.
	metrics := MtClassMetrics on: unpackaged newAnonymousSubclass.
	self assert: metrics depthInProject equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testProjectNameOfPackageNameWithHyphens [
	self assert: (MtClassMetrics projectNameOf: 'Seaside-Core') equals: 'Seaside'.
	self
		assert: (MtClassMetrics projectNameOf: 'MeteorScope-Tests-PackageFixture')
		equals: 'MeteorScope'
]

{ #category : 'tests' }
MtClassMetricsTest >> testProjectNameOfPackageNameWithoutHyphen [
	self assert: (MtClassMetrics projectNameOf: 'Kernel') equals: 'Kernel'
]

{ #category : 'tests' }
MtClassMetricsTest >> testCollectAll [
	| results |
	results := (MtClassMetrics on: MtClassMetricsFixtureWithVariables) collectAll.
	self assert: results type equals: #class.
	self
		assert: results resultDict
		equals: (Dictionary newFrom: {
					 (#numberOfMethods -> 2).
					 (#numberOfVariables -> 3).
					 (#inheritanceDepth -> 2).
					 (#depthInProject -> 0).
					 (#numberOfClassMethods -> 0).
					 (#numberOfClassVariables -> 0).
					 (#numberOfClassInstanceVariables -> 0) })
]

{ #category : 'tests' }
MtClassMetricsTest >> testCollectAllWithClassSideVariables [
	| results |
	results := (MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables) collectAll.
	self assert: results type equals: #class.
	self
		assert: results resultDict
		equals: (Dictionary newFrom: {
					 (#numberOfMethods -> 0).
					 (#numberOfVariables -> 0).
					 (#inheritanceDepth -> 2).
					 (#depthInProject -> 0).
					 (#numberOfClassMethods -> 1).
					 (#numberOfClassVariables -> 3).
					 (#numberOfClassInstanceVariables -> 2) })
]

{ #category : 'tests' }
MtClassMetricsTest >> testCollectAllSetsSubject [
	| results |
	results := (MtClassMetrics on: MtClassMetricsFixtureWithVariables) collectAll.
	self assert: results subject identicalTo: MtClassMetricsFixtureWithVariables.
	self assert: results children isEmpty
]

{ #category : 'tests' }
MtClassMetricsTest >> testCollectAllOnMetaclassSetsInstanceSideSubject [
	| results |
	results := (MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables class) collectAll.
	self
		assert: results subject
		identicalTo: MtClassMetricsFixtureWithClassSideVariables
]

{ #category : 'tests' }
MtClassMetricsTest >> testDefaultFFITypeRoots [
	"Referenced through Smalltalk globals so this test compiles in images without FFI"
	| metrics |
	((Smalltalk globals includesKey: #ExternalStructure) and: [
		 Smalltalk globals includesKey: #FFIEnumeration ]) ifFalse: [
		^ self skip: 'FFI is not loaded' ].
	metrics := MtClassMetrics on: MtClassMetricsFixtureEmpty.
	self
		assert: metrics ffiTypeRoots asArray
		equals: {
				(Smalltalk globals at: #ExternalStructure).
				(Smalltalk globals at: #FFIEnumeration) }
]

{ #category : 'tests' }
MtClassMetricsTest >> testIsFFITypeDirectSubclass [
	| metrics |
	metrics := MtClassMetrics on: MtScoreExclusionFixtureFFIType.
	metrics ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot }.
	self assert: metrics isFFIType
]

{ #category : 'tests' }
MtClassMetricsTest >> testIsFFITypeIndirectSubclass [
	| metrics |
	metrics := MtClassMetrics on: MtScoreExclusionFixtureFFITypeLeaf.
	metrics ffiTypeRoots: { MtClassMetricsFixtureEmpty. MtScoreExclusionFixtureFFIRoot }.
	self assert: metrics isFFIType
]

{ #category : 'tests' }
MtClassMetricsTest >> testIsFFITypeExcludesRootItself [
	| metrics |
	metrics := MtClassMetrics on: MtScoreExclusionFixtureFFIRoot.
	metrics ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot }.
	self deny: metrics isFFIType
]

{ #category : 'tests' }
MtClassMetricsTest >> testIsFFITypeUnrelatedClass [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithVariables.
	metrics ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot }.
	self deny: metrics isFFIType
]

{ #category : 'tests' }
MtClassMetricsTest >> testIsFFITypeOnOrdinaryClassWithDefaultRoots [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithVariables.
	self deny: metrics isFFIType
]

{ #category : 'tests' }
MtClassMetricsTest >> testFFITypeIsExcludedFromScore [
	| metrics |
	metrics := MtClassMetrics on: MtScoreExclusionFixtureFFIType.
	metrics ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot }.
	self assert: metrics isExcludedFromScore.
	self assert: metrics exclusionReasons equals: #( #ffiType )
]

{ #category : 'tests' }
MtClassMetricsTest >> testFFITypeIsExcludedFromScoreOnMetaclass [
	| metrics |
	metrics := MtClassMetrics on: MtScoreExclusionFixtureFFITypeLeaf class.
	metrics ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot }.
	self assert: metrics isExcludedFromScore.
	self assert: metrics exclusionReasons equals: #( #ffiType )
]

{ #category : 'tests' }
MtClassMetricsTest >> testOrdinaryClassIsNotExcludedFromScore [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithVariables.
	self deny: metrics isExcludedFromScore.
	self assert: metrics exclusionReasons isEmpty
]

{ #category : 'tests' }
MtClassMetricsTest >> testIsSharedPool [
	| metrics |
	metrics := MtClassMetrics on: MtScoreExclusionFixtureSharedPool.
	self assert: metrics isSharedPool
]

{ #category : 'tests' }
MtClassMetricsTest >> testIsSharedPoolOnMetaclass [
	| metrics |
	metrics := MtClassMetrics on: MtScoreExclusionFixtureSharedPool class.
	self assert: metrics isSharedPool
]

{ #category : 'tests' }
MtClassMetricsTest >> testIsSharedPoolOnOrdinaryClass [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables.
	self deny: metrics isSharedPool
]

{ #category : 'tests' }
MtClassMetricsTest >> testSharedPoolIsNotExcludedFromScore [
	| metrics |
	metrics := MtClassMetrics on: MtScoreExclusionFixtureSharedPool.
	self deny: metrics isExcludedFromScore.
	self assert: metrics exclusionReasons isEmpty
]
