"
I verify MtMeteorScoreExclusion, the meteor score exclusion policy: the class-level rules (traits, FFI type classes with default or custom roots, metaclass normalization, extensions within a package and the #shouldExcludeExtensions switch, test-related classes and extensions by test packages with the #shouldExcludeTestRelatedClasses switch), the SharedPool test behind the classSideState exemption, and the method-level rules (literal-only, no statements, primitive, FFI call) with their reasons, on both the instance side and the class side, using the MtScoreExclusionFixture* classes.

The fixtures live in test packages (MeteorScope-Tests, MeteorScope-Tests-PackageFixture), so the tests of the other class-level rules within a package use #exclusion or #exclusionWithFixtureRoot, which do not exclude test-related classes. Classes outside test packages (OrderedCollection, MtMeteorScoreExclusion, ClassTestCase from SUnit-Core) serve as negative cases and as a TestCase subclass outside a test package.
"
Class {
	#name : 'MtMeteorScoreExclusionTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScoreExclusionTest >> exclusion [
	"An exclusion policy that scores test-related classes, so that the fixtures of the test packages can show the other rules."

	^ MtMeteorScoreExclusion new
		  shouldExcludeTestRelatedClasses: false;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreExclusionTest >> exclusionWithFixtureRoot [
	^ self exclusion
		  ffiTypeRoots: { MtScoreExclusionFixtureFFIRoot };
		  yourself
]

{ #category : 'private' }
MtMeteorScoreExclusionTest >> method: aSelector [
	^ MtScoreExclusionFixture >> aSelector
]

{ #category : 'private' }
MtMeteorScoreExclusionTest >> classSideMethod: aSelector [
	^ MtScoreExclusionFixture class >> aSelector
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testDefaultFFITypeRoots [
	"Referenced through Smalltalk globals so this test compiles in images without FFI"

	((Smalltalk globals includesKey: #ExternalStructure) and: [
		 Smalltalk globals includesKey: #FFIEnumeration ]) ifFalse: [
		^ self skip: 'FFI is not loaded' ].
	self
		assert: MtMeteorScoreExclusion new ffiTypeRoots asArray
		equals: {
				(Smalltalk globals at: #ExternalStructure).
				(Smalltalk globals at: #FFIEnumeration) }
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsFFIType [
	| exclusion |
	exclusion := self exclusionWithFixtureRoot.
	self assert: (exclusion isFFIType: MtScoreExclusionFixtureFFIType).
	self assert: (exclusion isFFIType: MtScoreExclusionFixtureFFITypeLeaf).
	self deny: (exclusion isFFIType: MtScoreExclusionFixtureFFIRoot) description: 'a root itself is not an FFI type'.
	self deny: (exclusion isFFIType: MtClassMetricsFixtureWithVariables).
	self deny: (MtMeteorScoreExclusion new isFFIType: MtClassMetricsFixtureWithVariables)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsFFITypeWithSeveralRoots [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new
		             ffiTypeRoots: { MtClassMetricsFixtureEmpty. MtScoreExclusionFixtureFFIRoot };
		             yourself.
	self assert: (exclusion isFFIType: MtScoreExclusionFixtureFFITypeLeaf)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfFFIType [
	| exclusion |
	exclusion := self exclusionWithFixtureRoot.
	self assert: (exclusion exclusionReasonsOfClass: MtScoreExclusionFixtureFFIType) equals: #( #ffiType ).
	self assert: (exclusion exclusionReasonsOfClass: MtScoreExclusionFixtureFFITypeLeaf class) equals: #( #ffiType )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfTrait [
	self
		assert: (MtMeteorScoreExclusion new exclusionReasonsOfClass: MtMeteorScoreFixtureTrait)
		equals: #( #trait )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfOrdinaryClass [
	self assert: (MtMeteorScoreExclusion new exclusionReasonsOfClass: MtClassMetricsFixtureWithVariables) isEmpty.
	self assert: (self exclusionWithFixtureRoot exclusionReasonsOfClass: MtScoreExclusionFixtureSharedPool) isEmpty
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsSharedPool [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	self assert: (exclusion isSharedPool: MtScoreExclusionFixtureSharedPool).
	self assert: (exclusion isSharedPool: MtScoreExclusionFixtureSharedPool class).
	self deny: (exclusion isSharedPool: MtClassMetricsFixtureWithClassSideVariables)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsLiteralOnly [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	#( #literalNumber #literalArray #literalNestedBraceArray #literalStatements ) do: [ :each |
		self assert: (exclusion isLiteralOnly: (self method: each)) description: each ].
	#( #braceArrayWithNonLiteral #returnsSelf #notExcluded #empty #commentOnly ) do: [ :each |
		self deny: (exclusion isLiteralOnly: (self method: each)) description: each ].
	self assert: (exclusion isLiteralOnly: (self classSideMethod: #classLiteralString)).
	self deny: (exclusion isLiteralOnly: (self classSideMethod: #classNotExcluded))
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testHasNoStatements [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	#( #empty #commentOnly #primitiveWithoutFallback ) do: [ :each |
		self assert: (exclusion hasNoStatements: (self method: each)) description: each ].
	#( #returnsSelf #literalNumber #primitiveWithFallback ) do: [ :each |
		self deny: (exclusion hasNoStatements: (self method: each)) description: each ].
	self assert: (exclusion hasNoStatements: (self classSideMethod: #classCommentOnly)).
	self deny: (exclusion hasNoStatements: (self classSideMethod: #classNotExcluded))
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsPrimitive [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	#( #primitiveWithFallback #primitiveWithoutFallback ) do: [ :each |
		self assert: (exclusion isPrimitive: (self method: each)) description: each ].
	#( #nonPrimitivePragma #returnsSelf ) do: [ :each |
		self deny: (exclusion isPrimitive: (self method: each)) description: each ].
	self assert: (exclusion isPrimitive: (self classSideMethod: #classPrimitiveWithFallback)).
	self deny: (exclusion isPrimitive: (self classSideMethod: #classNotExcluded))
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsFFICall [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	#( #callsFFI #callsFFIWithLibrary ) do: [ :each |
		self assert: (exclusion isFFICall: (self method: each)) description: each ].
	#( #callsNonFFISelectorStartingWithFfi #notExcluded ) do: [ :each |
		self deny: (exclusion isFFICall: (self method: each)) description: each ].
	self assert: (exclusion isFFICall: (self classSideMethod: #classCallsFFI)).
	self deny: (exclusion isFFICall: (self classSideMethod: #classNotExcluded))
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfMethod [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	self assert: (exclusion exclusionReasonsOfMethod: (self method: #literalArray)) equals: #( #literalOnly ).
	self assert: (exclusion exclusionReasonsOfMethod: (self method: #commentOnly)) equals: #( #noStatements ).
	self assert: (exclusion exclusionReasonsOfMethod: (self method: #primitiveWithFallback)) equals: #( #primitive ).
	self assert: (exclusion exclusionReasonsOfMethod: (self method: #callsFFI)) equals: #( #ffiCall )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfMethodWhenSeveralRulesMatch [
	self
		assert: (MtMeteorScoreExclusion new exclusionReasonsOfMethod: (self method: #primitiveWithoutFallback))
		equals: #( #noStatements #primitive )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfClassSideMethod [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	self assert: (exclusion exclusionReasonsOfMethod: (self classSideMethod: #classLiteralString)) equals: #( #literalOnly ).
	self assert: (exclusion exclusionReasonsOfMethod: (self classSideMethod: #classCommentOnly)) equals: #( #noStatements ).
	self assert: (exclusion exclusionReasonsOfMethod: (self classSideMethod: #classPrimitiveWithFallback)) equals: #( #primitive ).
	self assert: (exclusion exclusionReasonsOfMethod: (self classSideMethod: #classCallsFFI)) equals: #( #ffiCall )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testMethodNotExcluded [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	#( #notExcluded #braceArrayWithNonLiteral #nonPrimitivePragma #callsNonFFISelectorStartingWithFfi ) do: [ :each |
		self assert: (exclusion exclusionReasonsOfMethod: (self method: each)) isEmpty description: each ].
	self assert: (exclusion exclusionReasonsOfMethod: (self classSideMethod: #classNotExcluded)) isEmpty
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testShouldExcludeExtensionsDefaultsToFalse [
	self deny: MtMeteorScoreExclusion new shouldExcludeExtensions.
	self assert: (MtMeteorScoreExclusion new
			 shouldExcludeExtensions: true;
			 shouldExcludeExtensions)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsExtensionIn [
	| exclusion fixturePackage |
	exclusion := MtMeteorScoreExclusion new.
	fixturePackage := MtPackageMetricsFixtureA package.
	self assert: (exclusion isExtension: MtPackageMetricsFixtureExtensionTargetA in: fixturePackage).
	self assert: (exclusion isExtension: MtPackageMetricsFixtureExtensionTargetA class in: fixturePackage).
	self deny: (exclusion isExtension: MtPackageMetricsFixtureA in: fixturePackage).
	self deny: (exclusion isExtension: MtPackageMetricsFixtureExtensionTargetA in: MtPackageMetricsFixtureExtensionTargetA package).
	self deny: (exclusion isExtension: MtMeteorScoreFixture in: fixturePackage) description: 'an unrelated package does not extend the class'
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfClassInPackage [
	| exclusion fixturePackage |
	exclusion := self exclusion.
	fixturePackage := MtPackageMetricsFixtureA package.
	self assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA in: fixturePackage) isEmpty.
	self assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureA in: fixturePackage) isEmpty.
	self assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreFixtureTrait in: fixturePackage) equals: #( #trait ).
	self
		assert: (self exclusionWithFixtureRoot exclusionReasonsOfClass: MtScoreExclusionFixtureFFIType in: fixturePackage)
		equals: #( #ffiType )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfClassInPackageWhenShouldExcludeExtensions [
	| exclusion fixturePackage |
	exclusion := self exclusion
		             shouldExcludeExtensions: true;
		             yourself.
	fixturePackage := MtPackageMetricsFixtureA package.
	self
		assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA in: fixturePackage)
		equals: #( #extension ).
	self
		assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA class in: fixturePackage)
		equals: #( #extension )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfNonExtensionWhenShouldExcludeExtensions [
	| exclusion fixturePackage |
	exclusion := self exclusion
		             shouldExcludeExtensions: true;
		             yourself.
	fixturePackage := MtPackageMetricsFixtureA package.
	self assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureA in: fixturePackage) isEmpty.
	self
		assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA in: MtPackageMetricsFixtureExtensionTargetA package)
		isEmpty.
	self assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreFixtureTrait in: fixturePackage) equals: #( #trait ).
	self assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreFixture in: fixturePackage) isEmpty description: 'an unrelated package does not extend the class'
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsExcludedClassInPackage [
	| exclusion fixturePackage |
	exclusion := self exclusionWithFixtureRoot.
	fixturePackage := MtPackageMetricsFixtureA package.
	self assert: (exclusion isExcludedClass: MtMeteorScoreFixtureTrait in: fixturePackage).
	self assert: (exclusion isExcludedClass: MtScoreExclusionFixtureFFIType in: fixturePackage).
	self assert: (exclusion isExcludedClass: MtScoreExclusionFixtureFFIType class in: fixturePackage).
	self deny: (exclusion isExcludedClass: MtPackageMetricsFixtureA in: fixturePackage).
	self deny: (exclusion isExcludedClass: MtPackageMetricsFixtureExtensionTargetA in: fixturePackage).
	exclusion shouldExcludeExtensions: true.
	self assert: (exclusion isExcludedClass: MtPackageMetricsFixtureExtensionTargetA in: fixturePackage).
	self deny: (exclusion isExcludedClass: MtPackageMetricsFixtureA in: fixturePackage)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsExcludedMethod [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	#( #literalArray #commentOnly #primitiveWithFallback #primitiveWithoutFallback #callsFFI ) do: [ :each |
		self assert: (exclusion isExcludedMethod: (self method: each)) description: each ].
	self deny: (exclusion isExcludedMethod: (self method: #notExcluded)).
	self assert: (exclusion isExcludedMethod: (self classSideMethod: #classLiteralString)).
	self deny: (exclusion isExcludedMethod: (self classSideMethod: #classNotExcluded))
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testShouldExcludeTestRelatedClassesDefaultsToTrue [
	self assert: MtMeteorScoreExclusion new shouldExcludeTestRelatedClasses.
	self deny: (MtMeteorScoreExclusion new
			 shouldExcludeTestRelatedClasses: false;
			 shouldExcludeTestRelatedClasses)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testTestRootNamesAndPackageNameRegexes [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	self assert: exclusion testRootNames equals: #( #TestCase #TestSuite #TestResource ).
	self assert: exclusion testPackageNameRegexes equals: #( '.*-Tests.*' '.*-Test' '.*Test-.*' '.*Tests' )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsTestClass [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	self assert: (exclusion isTestClass: ClassTestCase).
	self assert: (exclusion isTestClass: ClassTestCase class).
	self assert: (exclusion isTestClass: self class).
	self deny: (exclusion isTestClass: TestCase) description: 'a root itself is not a test class'.
	self deny: (exclusion isTestClass: TestSuite).
	self deny: (exclusion isTestClass: TestResource).
	self deny: (exclusion isTestClass: OrderedCollection).
	self deny: (exclusion isTestClass: MtMeteorScoreFixture)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsTestPackageName [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	#( 'MeteorScope-Tests' 'MeteorScope-Tests-PackageFixture' 'Foo-Test' 'FooTest-Core' 'FooTests' 'Foo-Tests-Bar' ) do: [ :each |
		self assert: (exclusion isTestPackageName: each) description: each ].
	#( 'MeteorScope-Scorer' 'Foo-tests' 'Foo-test' 'Footest-Core' 'Footests' 'Foo-Testing' 'TestFoo' 'Collections-Sequenceable' ) do: [ :each |
		self deny: (exclusion isTestPackageName: each) description: each ]
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testIsTestRelatedIn [
	| exclusion scorerPackage |
	exclusion := MtMeteorScoreExclusion new.
	scorerPackage := MtMeteorScoreExclusion package.
	self assert: (exclusion isTestRelated: ClassTestCase in: ClassTestCase package) description: 'a TestCase subclass outside a test package'.
	self assert: (exclusion isTestRelated: ClassTestCase class in: ClassTestCase package).
	self assert: (exclusion isTestRelated: MtMeteorScoreFixture in: MtMeteorScoreFixture package) description: 'a class of a test package'.
	self assert: (exclusion isTestRelated: MtMeteorScoreFixture class in: MtMeteorScoreFixture package).
	self assert: (exclusion isTestRelated: MtPackageMetricsFixtureExtensionTargetA in: MtPackageMetricsFixtureA package).
	self deny: (exclusion isTestRelated: MtMeteorScoreExclusion in: scorerPackage).
	self deny: (exclusion isTestRelated: MtMeteorScoreExclusion class in: scorerPackage).
	self deny: (exclusion isTestRelated: OrderedCollection in: OrderedCollection package).
	self deny: (exclusion isTestRelated: TestCase in: TestCase package) description: 'the root itself, in SUnit-Core'
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfTestCaseSubclass [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	self assert: (exclusion exclusionReasonsOfClass: ClassTestCase in: ClassTestCase package) equals: #( #testRelated ).
	self assert: (exclusion exclusionReasonsOfClass: ClassTestCase class in: ClassTestCase package) equals: #( #testRelated ).
	self assert: (exclusion exclusionReasonsOfClass: self class in: self class package) equals: #( #testRelated ).
	self assert: (exclusion exclusionReasonsOfClass: self class class in: self class package) equals: #( #testRelated ).
	self assert: (exclusion isExcludedClass: ClassTestCase in: ClassTestCase package)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfClassInTestPackage [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new.
	self assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreFixture in: MtMeteorScoreFixture package) equals: #( #testRelated ).
	self assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureA in: MtPackageMetricsFixtureA package) equals: #( #testRelated ).
	self assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureA class in: MtPackageMetricsFixtureA package) equals: #( #testRelated ).
	self assert: (exclusion isExcludedClass: MtMeteorScoreFixture in: MtMeteorScoreFixture package).
	self assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreExclusion in: MtMeteorScoreExclusion package) isEmpty.
	self assert: (exclusion exclusionReasonsOfClass: OrderedCollection in: OrderedCollection package) isEmpty.
	self deny: (exclusion isExcludedClass: OrderedCollection in: OrderedCollection package)
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfExtensionByTestPackage [
	"MeteorScope-Tests-PackageFixture, a test package, only extends MtPackageMetricsFixtureExtensionTargetA; its extension part is test related because the scored package's name matches, which also holds for a class outside test packages such as OrderedCollection."

	| exclusion fixturePackage |
	exclusion := MtMeteorScoreExclusion new.
	fixturePackage := MtPackageMetricsFixtureA package.
	self
		assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA in: fixturePackage)
		equals: #( #testRelated ).
	self
		assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA class in: fixturePackage)
		equals: #( #testRelated ).
	self assert: (exclusion isTestRelated: OrderedCollection in: fixturePackage) description: 'judged by the scored package name too'.
	self assert: (exclusion exclusionReasonsOfClass: OrderedCollection in: fixturePackage) equals: #( #testRelated )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testTestRelatedClassesAreNotExcludedWhenDisabled [
	| exclusion |
	exclusion := MtMeteorScoreExclusion new
		             shouldExcludeTestRelatedClasses: false;
		             yourself.
	self assert: (exclusion exclusionReasonsOfClass: ClassTestCase in: ClassTestCase package) isEmpty.
	self assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreFixture in: MtMeteorScoreFixture package) isEmpty.
	self assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA in: MtPackageMetricsFixtureA package) isEmpty.
	self deny: (exclusion isExcludedClass: MtMeteorScoreFixture in: MtMeteorScoreFixture package).
	self assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreFixtureTrait in: MtMeteorScoreFixtureTrait package) equals: #( #trait ).
	self assert: (exclusion isTestRelated: MtMeteorScoreFixture in: MtMeteorScoreFixture package) description: 'the predicate does not depend on the setting'
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOrderWithTestRelatedAndExtension [
	| exclusion fixturePackage |
	exclusion := MtMeteorScoreExclusion new
		             shouldExcludeExtensions: true;
		             yourself.
	fixturePackage := MtPackageMetricsFixtureA package.
	self
		assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA in: fixturePackage)
		equals: #( #testRelated #extension ).
	self
		assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreFixtureTrait in: MtMeteorScoreFixtureTrait package)
		equals: #( #trait #testRelated )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOrderWithFFITypeAndTestRelated [
	| exclusion |
	exclusion := self exclusionWithFixtureRoot
		             shouldExcludeTestRelatedClasses: true;
		             shouldExcludeExtensions: true;
		             yourself.
	self
		assert: (exclusion exclusionReasonsOfClass: MtScoreExclusionFixtureFFIType in: MtPackageMetricsFixtureA package)
		equals: #( #ffiType #testRelated )
]
