"
I am a fixture class providing methods with a known, fixed block-nesting depth (0, 1, and 2 levels), used to verify MtNestingDepthAnalyzer.
"
Class {
	#name : 'MtNestingDepthAnalyzerFixture',
	#superclass : 'Object',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtNestingDepthAnalyzerFixture >> withoutNesting: x [
	^ x + 1
]

{ #category : 'examples' }
MtNestingDepthAnalyzerFixture >> oneLevelNesting: x [
	x > 0 ifTrue: [ ^ 1 ].
	^ 0
]

{ #category : 'examples' }
MtNestingDepthAnalyzerFixture >> twoLevelNesting: x [
	x > 0 ifTrue: [
		x even ifTrue: [ ^ 1 ] ifFalse: [ ^ 2 ] ].
	^ 0
]
