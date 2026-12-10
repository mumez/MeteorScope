"
I verify MtMeteorScoreExclusion, the meteor score exclusion policy: the class-level rules (traits, FFI type classes with default or custom roots, metaclass normalization, extensions within a package and the #excludesExtensions switch), the SharedPool test behind the classSideState exemption, and the method-level rules (literal-only, no statements, primitive, FFI call) with their reasons, on both the instance side and the class side, using the MtScoreExclusionFixture* classes.
"
Class {
	#name : 'MtMeteorScoreExclusionTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScoreExclusionTest >> exclusionWithFixtureRoot [
	^ MtMeteorScoreExclusion new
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
MtMeteorScoreExclusionTest >> testExcludesExtensionsDefaultsToFalse [
	self deny: MtMeteorScoreExclusion new excludesExtensions.
	self assert: (MtMeteorScoreExclusion new
			 excludesExtensions: true;
			 excludesExtensions)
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
	exclusion := MtMeteorScoreExclusion new.
	fixturePackage := MtPackageMetricsFixtureA package.
	self assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureExtensionTargetA in: fixturePackage) isEmpty.
	self assert: (exclusion exclusionReasonsOfClass: MtPackageMetricsFixtureA in: fixturePackage) isEmpty.
	self assert: (exclusion exclusionReasonsOfClass: MtMeteorScoreFixtureTrait in: fixturePackage) equals: #( #trait ).
	self
		assert: (self exclusionWithFixtureRoot exclusionReasonsOfClass: MtScoreExclusionFixtureFFIType in: fixturePackage)
		equals: #( #ffiType )
]

{ #category : 'tests' }
MtMeteorScoreExclusionTest >> testExclusionReasonsOfClassInPackageWhenExcludesExtensions [
	| exclusion fixturePackage |
	exclusion := MtMeteorScoreExclusion new
		             excludesExtensions: true;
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
MtMeteorScoreExclusionTest >> testExclusionReasonsOfNonExtensionWhenExcludesExtensions [
	| exclusion fixturePackage |
	exclusion := MtMeteorScoreExclusion new
		             excludesExtensions: true;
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
	exclusion excludesExtensions: true.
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
