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
