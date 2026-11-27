"
I am a fixture class providing methods with a known, fixed number of ifTrue:ifFalse: / ifFalse:ifTrue: sends (0, 1, or 2, including a nested case and a one-way ifTrue: that must not be counted), used to verify MtIfTrueIfFalseAnalyzer.
"
Class {
	#name : 'MtIfTrueIfFalseAnalyzerFixture',
	#superclass : 'Object',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtIfTrueIfFalseAnalyzerFixture >> withoutConditional: x [
	^ x + 1
]

{ #category : 'examples' }
MtIfTrueIfFalseAnalyzerFixture >> onlyIfTrue: x [
	x > 0 ifTrue: [ ^ 1 ].
	^ 0
]

{ #category : 'examples' }
MtIfTrueIfFalseAnalyzerFixture >> oneConditional: x [
	^ x > 0
		ifTrue: [ 1 ]
		ifFalse: [ 2 ]
]

{ #category : 'examples' }
MtIfTrueIfFalseAnalyzerFixture >> reversedConditional: x [
	^ x > 0
		ifFalse: [ 1 ]
		ifTrue: [ 2 ]
]

{ #category : 'examples' }
MtIfTrueIfFalseAnalyzerFixture >> twoConditionals: x [
	^ x > 0
		ifTrue: [ x even ifTrue: [ 1 ] ifFalse: [ 2 ] ]
		ifFalse: [ 0 ]
]
