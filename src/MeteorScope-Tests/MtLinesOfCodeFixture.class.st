"
I am a fixture class providing methods with a known, fixed lines-of-code count (including one with a comment line), used to verify MtMethodMetrics>>#linesOfCode.
"
Class {
	#name : 'MtLinesOfCodeFixture',
	#superclass : 'Object',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtLinesOfCodeFixture >> twoLineMethod: x [
	^ x + 1
]

{ #category : 'examples' }
MtLinesOfCodeFixture >> fourLineMethod: x [
	| y |
	y := x + 1.
	^ y * 2
]

{ #category : 'examples' }
MtLinesOfCodeFixture >> methodWithComment: x [
	"a comment line"
	^ x
]
