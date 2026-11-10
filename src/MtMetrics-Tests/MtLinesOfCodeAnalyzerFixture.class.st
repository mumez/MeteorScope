"
I am a fixture class providing methods with a known, fixed lines-of-code count (including one with a comment line), used to verify MtLinesOfCodeAnalyzer.
"
Class {
	#name : 'MtLinesOfCodeAnalyzerFixture',
	#superclass : 'Object',
	#category : 'MtMetrics-Tests',
	#package : 'MtMetrics-Tests'
}

{ #category : 'examples' }
MtLinesOfCodeAnalyzerFixture >> twoLineMethod: x [
	^ x + 1
]

{ #category : 'examples' }
MtLinesOfCodeAnalyzerFixture >> fourLineMethod: x [
	| y |
	y := x + 1.
	^ y * 2
]

{ #category : 'examples' }
MtLinesOfCodeAnalyzerFixture >> methodWithComment: x [
	"a comment line"
	^ x
]
