Class {
	#name : 'MtMethodMetricsTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtMethodMetricsTest >> testLinesOfCode [
	| metrics |
	metrics := MtMethodMetrics on: (MtLinesOfCodeFixture >> #fourLineMethod:).
	self assert: metrics linesOfCode equals: 4
]

{ #category : 'tests' }
MtMethodMetricsTest >> testLinesOfCodeOnClassSideMethod [
	| metrics |
	metrics := MtMethodMetrics on: (MtClassMetricsFixtureWithClassSideVariables class >> #x).
	self assert: metrics linesOfCode equals: 1
]

{ #category : 'tests' }
MtMethodMetricsTest >> testNumberOfArguments [
	| metrics |
	metrics := MtMethodMetrics on: (MtLinesOfCodeFixture >> #fourLineMethod:).
	self assert: metrics numberOfArguments equals: 1
]

{ #category : 'tests' }
MtMethodMetricsTest >> testNumberOfArgumentsWhenNone [
	| metrics |
	metrics := MtMethodMetrics on: (MtClassMetricsFixtureWithClassSideVariables class >> #x).
	self assert: metrics numberOfArguments equals: 0
]

{ #category : 'tests' }
MtMethodMetricsTest >> testNumberOfTemporaryVariables [
	| metrics |
	metrics := MtMethodMetrics on: (MtLinesOfCodeFixture >> #fourLineMethod:).
	self assert: metrics numberOfTemporaryVariables equals: 1
]

{ #category : 'tests' }
MtMethodMetricsTest >> testNumberOfTemporaryVariablesExcludesArguments [
	| metrics |
	metrics := MtMethodMetrics on: (MtLinesOfCodeFixture >> #twoLineMethod:).
	self assert: metrics numberOfTemporaryVariables equals: 0
]

{ #category : 'tests' }
MtMethodMetricsTest >> testNestingDepth [
	| metrics |
	metrics := MtMethodMetrics on: (MtNestingDepthAnalyzerFixture >> #twoLevelNesting:).
	self assert: metrics nestingDepth equals: 2
]

{ #category : 'tests' }
MtMethodMetricsTest >> testNumberOfIfTrueIfFalse [
	| metrics |
	metrics := MtMethodMetrics on: (MtIfTrueIfFalseAnalyzerFixture >> #twoConditionals:).
	self assert: metrics numberOfIfTrueIfFalse equals: 2
]

{ #category : 'tests' }
MtMethodMetricsTest >> testInheritedVariables [
	| metrics |
	metrics := MtMethodMetrics on: (MtInheritedVariableAnalyzerFixtureLeaf >> #accessBothInheritedVars).
	self assert: metrics inheritedVariables equals: (Dictionary newFrom: { #superVarA -> 2. #superVarB -> 1 })
]

{ #category : 'tests' }
MtMethodMetricsTest >> testInheritedVariablesOnClassSideMethod [
	| metrics |
	metrics := MtMethodMetrics on: (MtInheritedVariableAnalyzerFixtureLeaf class >> #accessBothInheritedClassVars).
	self assert: metrics inheritedVariables equals: (Dictionary newFrom: { #classVarA -> 2. #classVarB -> 1 })
]

{ #category : 'tests' }
MtMethodMetricsTest >> testCollectAll [
	| results |
	results := (MtMethodMetrics on: (MtLinesOfCodeFixture >> #fourLineMethod:)) collectAll.
	self assert: results type equals: #method.
	self
		assert: results resultDict
		equals: (Dictionary newFrom: {
					 (#linesOfCode -> 4).
					 (#numberOfArguments -> 1).
					 (#numberOfTemporaryVariables -> 1).
					 (#nestingDepth -> 0).
					 (#numberOfIfTrueIfFalse -> 0).
					 (#inheritedVariables -> Dictionary new) })
]

{ #category : 'tests' }
MtMethodMetricsTest >> testCollectAllOnClassSideMethod [
	| results |
	results := (MtMethodMetrics on: (MtInheritedVariableAnalyzerFixtureLeaf class >> #accessBothInheritedClassVars)) collectAll.
	self assert: results type equals: #method.
	self
		assert: (results at: #inheritedVariables)
		equals: (Dictionary newFrom: { (#classVarA -> 2). (#classVarB -> 1) })
]

{ #category : 'tests' }
MtMethodMetricsTest >> testCollectAllSetsSubject [
	| method results |
	method := MtLinesOfCodeFixture >> #fourLineMethod:.
	results := (MtMethodMetrics on: method) collectAll.
	self assert: results subject identicalTo: method.
	self assert: results children isEmpty
]

{ #category : 'tests' }
MtMethodMetricsTest >> testCollectAllOnClassSideMethodSetsSubject [
	| method results |
	method := MtClassMetricsFixtureWithClassSideVariables class >> #x.
	results := (MtMethodMetrics on: method) collectAll.
	self assert: results subject identicalTo: method.
	self assert: results children isEmpty
]

{ #category : 'private' }
MtMethodMetricsTest >> exclusionMetricsOf: aSelector [
	^ MtMethodMetrics on: MtScoreExclusionFixture >> aSelector
]

{ #category : 'private' }
MtMethodMetricsTest >> exclusionMetricsOfClassSide: aSelector [
	^ MtMethodMetrics on: MtScoreExclusionFixture class >> aSelector
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsLiteralOnly [
	#( #literalNumber #literalArray #literalNestedBraceArray #literalStatements ) do: [ :each |
		self assert: (self exclusionMetricsOf: each) isLiteralOnly description: each ]
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsLiteralOnlyOnClassSideMethod [
	self assert: (self exclusionMetricsOfClassSide: #classLiteralString) isLiteralOnly.
	self deny: (self exclusionMetricsOfClassSide: #classNotExcluded) isLiteralOnly
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsLiteralOnlyWhenNotLiteral [
	#( #braceArrayWithNonLiteral #returnsSelf #notExcluded #empty #commentOnly ) do: [ :each |
		self deny: (self exclusionMetricsOf: each) isLiteralOnly description: each ]
]

{ #category : 'tests' }
MtMethodMetricsTest >> testHasNoStatements [
	#( #empty #commentOnly #primitiveWithoutFallback ) do: [ :each |
		self assert: (self exclusionMetricsOf: each) hasNoStatements description: each ]
]

{ #category : 'tests' }
MtMethodMetricsTest >> testHasNoStatementsOnClassSideMethod [
	self assert: (self exclusionMetricsOfClassSide: #classCommentOnly) hasNoStatements.
	self deny: (self exclusionMetricsOfClassSide: #classNotExcluded) hasNoStatements
]

{ #category : 'tests' }
MtMethodMetricsTest >> testHasNoStatementsWhenStatementsExist [
	#( #returnsSelf #literalNumber #primitiveWithFallback ) do: [ :each |
		self deny: (self exclusionMetricsOf: each) hasNoStatements description: each ]
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsPrimitive [
	#( #primitiveWithFallback #primitiveWithoutFallback ) do: [ :each |
		self assert: (self exclusionMetricsOf: each) isPrimitive description: each ]
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsPrimitiveOnClassSideMethod [
	self assert: (self exclusionMetricsOfClassSide: #classPrimitiveWithFallback) isPrimitive.
	self deny: (self exclusionMetricsOfClassSide: #classNotExcluded) isPrimitive
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsPrimitiveWhenOtherPragmaOrNone [
	#( #nonPrimitivePragma #returnsSelf ) do: [ :each |
		self deny: (self exclusionMetricsOf: each) isPrimitive description: each ]
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsFFICall [
	#( #callsFFI #callsFFIWithLibrary ) do: [ :each |
		self assert: (self exclusionMetricsOf: each) isFFICall description: each ]
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsFFICallOnClassSideMethod [
	self assert: (self exclusionMetricsOfClassSide: #classCallsFFI) isFFICall.
	self deny: (self exclusionMetricsOfClassSide: #classNotExcluded) isFFICall
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsFFICallWhenNoFFISend [
	#( #callsNonFFISelectorStartingWithFfi #notExcluded ) do: [ :each |
		self deny: (self exclusionMetricsOf: each) isFFICall description: each ]
]

{ #category : 'tests' }
MtMethodMetricsTest >> testExclusionReasons [
	self assert: (self exclusionMetricsOf: #literalArray) exclusionReasons equals: #( #literalOnly ).
	self assert: (self exclusionMetricsOf: #commentOnly) exclusionReasons equals: #( #noStatements ).
	self assert: (self exclusionMetricsOf: #primitiveWithFallback) exclusionReasons equals: #( #primitive ).
	self assert: (self exclusionMetricsOf: #callsFFI) exclusionReasons equals: #( #ffiCall )
]

{ #category : 'tests' }
MtMethodMetricsTest >> testExclusionReasonsWhenSeveralRulesMatch [
	self
		assert: (self exclusionMetricsOf: #primitiveWithoutFallback) exclusionReasons
		equals: #( #noStatements #primitive )
]

{ #category : 'tests' }
MtMethodMetricsTest >> testExclusionReasonsOnClassSideMethod [
	self assert: (self exclusionMetricsOfClassSide: #classLiteralString) exclusionReasons equals: #( #literalOnly ).
	self assert: (self exclusionMetricsOfClassSide: #classCommentOnly) exclusionReasons equals: #( #noStatements ).
	self assert: (self exclusionMetricsOfClassSide: #classPrimitiveWithFallback) exclusionReasons equals: #( #primitive ).
	self assert: (self exclusionMetricsOfClassSide: #classCallsFFI) exclusionReasons equals: #( #ffiCall )
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsExcludedFromScore [
	#( #literalNumber #empty #primitiveWithFallback #callsFFI ) do: [ :each |
		self assert: (self exclusionMetricsOf: each) isExcludedFromScore description: each ].
	self assert: (self exclusionMetricsOfClassSide: #classCallsFFI) isExcludedFromScore
]

{ #category : 'tests' }
MtMethodMetricsTest >> testIsNotExcludedFromScore [
	#( #notExcluded #braceArrayWithNonLiteral #nonPrimitivePragma #callsNonFFISelectorStartingWithFfi ) do: [ :each |
		| metrics |
		metrics := self exclusionMetricsOf: each.
		self deny: metrics isExcludedFromScore description: each.
		self assert: metrics exclusionReasons isEmpty description: each ].
	self deny: (self exclusionMetricsOfClassSide: #classNotExcluded) isExcludedFromScore
]
