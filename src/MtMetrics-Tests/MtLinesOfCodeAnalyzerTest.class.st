"
I verify that MtLinesOfCodeAnalyzer correctly measures the lines-of-code of a compiled method, including comment lines and excluding blank lines.
"
Class {
	#name : 'MtLinesOfCodeAnalyzerTest',
	#superclass : 'TestCase',
	#category : 'MtMetrics-Tests',
	#package : 'MtMetrics-Tests'
}

{ #category : 'tests' }
MtLinesOfCodeAnalyzerTest >> testTwoLineMethod [
	| loc |
	loc := MtLinesOfCodeAnalyzer linesOfCodeOf: (MtLinesOfCodeAnalyzerFixture >> #twoLineMethod:).
	self assert: loc equals: 2
]

{ #category : 'tests' }
MtLinesOfCodeAnalyzerTest >> testFourLineMethod [
	| loc |
	loc := MtLinesOfCodeAnalyzer linesOfCodeOf: (MtLinesOfCodeAnalyzerFixture >> #fourLineMethod:).
	self assert: loc equals: 4
]

{ #category : 'tests' }
MtLinesOfCodeAnalyzerTest >> testMethodWithComment [
	| loc |
	loc := MtLinesOfCodeAnalyzer linesOfCodeOf: (MtLinesOfCodeAnalyzerFixture >> #methodWithComment:).
	self assert: loc equals: 3
]

{ #category : 'tests' }
MtLinesOfCodeAnalyzerTest >> testClassSideMethod [
	| loc |
	loc := MtLinesOfCodeAnalyzer linesOfCodeOf: (MtClassMetricsFixtureWithClassSideVariables class >> #x).
	self assert: loc equals: 1
]
