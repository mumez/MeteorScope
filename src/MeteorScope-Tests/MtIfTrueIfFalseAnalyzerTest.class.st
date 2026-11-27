Class {
	#name : 'MtIfTrueIfFalseAnalyzerTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtIfTrueIfFalseAnalyzerTest >> testWithoutConditional [
	| count |
	count := MtIfTrueIfFalseAnalyzer countOf: (MtIfTrueIfFalseAnalyzerFixture >> #withoutConditional:).
	self assert: count equals: 0
]

{ #category : 'tests' }
MtIfTrueIfFalseAnalyzerTest >> testOnlyIfTrueIsNotCounted [
	| count |
	count := MtIfTrueIfFalseAnalyzer countOf: (MtIfTrueIfFalseAnalyzerFixture >> #onlyIfTrue:).
	self assert: count equals: 0
]

{ #category : 'tests' }
MtIfTrueIfFalseAnalyzerTest >> testIfTrueIfFalse [
	| count |
	count := MtIfTrueIfFalseAnalyzer countOf: (MtIfTrueIfFalseAnalyzerFixture >> #oneConditional:).
	self assert: count equals: 1
]

{ #category : 'tests' }
MtIfTrueIfFalseAnalyzerTest >> testIfFalseIfTrue [
	| count |
	count := MtIfTrueIfFalseAnalyzer countOf: (MtIfTrueIfFalseAnalyzerFixture >> #reversedConditional:).
	self assert: count equals: 1
]

{ #category : 'tests' }
MtIfTrueIfFalseAnalyzerTest >> testNestedConditionals [
	| count |
	count := MtIfTrueIfFalseAnalyzer countOf: (MtIfTrueIfFalseAnalyzerFixture >> #twoConditionals:).
	self assert: count equals: 2
]
