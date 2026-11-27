"
I verify that MtNestingDepthAnalyzer correctly measures the maximum block-nesting depth of a compiled method's AST.
"
Class {
	#name : 'MtNestingDepthAnalyzerTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtNestingDepthAnalyzerTest >> testWithoutNesting [
	| depth |
	depth := MtNestingDepthAnalyzer depthOf: (MtNestingDepthAnalyzerFixture >> #withoutNesting:).
	self assert: depth equals: 0
]

{ #category : 'tests' }
MtNestingDepthAnalyzerTest >> testOneLevelNesting [
	| depth |
	depth := MtNestingDepthAnalyzer depthOf: (MtNestingDepthAnalyzerFixture >> #oneLevelNesting:).
	self assert: depth equals: 1
]

{ #category : 'tests' }
MtNestingDepthAnalyzerTest >> testTwoLevelNesting [
	| depth |
	depth := MtNestingDepthAnalyzer depthOf: (MtNestingDepthAnalyzerFixture >> #twoLevelNesting:).
	self assert: depth equals: 2
]
