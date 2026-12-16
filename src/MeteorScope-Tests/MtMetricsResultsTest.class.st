"
I verify the tree structure of MtMetricsResults: results start with no children, and #addChild: appends child results in order.
"
Class {
	#name : 'MtMetricsResultsTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtMetricsResultsTest >> testAddChild [
	| parent first second |
	parent := MtMetricsResults for: (MtClassMetrics on: MtClassMetricsFixtureEmpty).
	first := MtMetricsResults for: (MtMethodMetrics on: MtLinesOfCodeFixture >> #fourLineMethod:).
	second := MtMetricsResults for: (MtMethodMetrics on: MtClassMetricsFixtureWithClassSideVariables class >> #x).
	self assert: (parent addChild: first) identicalTo: first.
	parent addChild: second.
	self assert: parent children asArray equals: { first. second }
]

{ #category : 'tests' }
MtMetricsResultsTest >> testChildrenEmptyByDefault [
	| results |
	results := MtMetricsResults for: (MtClassMetrics on: MtClassMetricsFixtureEmpty).
	self assert: results children isEmpty
]
