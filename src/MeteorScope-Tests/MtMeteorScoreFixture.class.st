"
I am a fixture class with known meteor score items, used to verify MtMeteorClassScorer on both the instance side and the class side.

Expected breakdown (score 16):
- numberOfVariables: 5 instance variables -> low risk, 1 point
- classSideState: 3 class variables -> low risk, 1 point
- numberOfArguments: worst is #args14:... (14 arguments, high risk plus one doubling = 12 points), plus 0.5 for each of the two other methods graded middle or high risk (#args5:... on the instance side and #classArgs7:... on the class side) -> 13 points; #args4:... is only low risk, so it does not add to the spread
- nestingDepth: worst is the class-side #classNestedThreeLevels: (depth 3, low risk) -> 1 point

Deliberately ignored method: #excludedPrimitiveNestedSixLevels: is a primitive method (excluded from scoring), so its nesting depth of 6 must not count.

Trait-provided methods are covered by MtMeteorScoreFixtureTraitUser instead, because using a trait adds the TraitedClass methods to the class side and would change this class's totalMethods.
"
Class {
	#name : 'MtMeteorScoreFixture',
	#superclass : 'Object',
	#instVars : [
		'varA',
		'varB',
		'varC',
		'varD',
		'varE'
	],
	#classVars : [
		'ClassVarA',
		'ClassVarB',
		'ClassVarC'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtMeteorScoreFixture class >> classArgs7: a b: b c: c d: d e: e f: f g: g [
	^ a
]

{ #category : 'examples' }
MtMeteorScoreFixture class >> classNestedThreeLevels: x [
	x > 0 ifTrue: [
		x > 1 ifTrue: [
			x > 2 ifTrue: [ ^ 3 ] ] ].
	^ 0
]

{ #category : 'examples' }
MtMeteorScoreFixture >> args14: a b: b c: c d: d e: e f: f g: g h: h i: i j: j k: k l: l m: m n: n [
	^ a
]

{ #category : 'examples' }
MtMeteorScoreFixture >> args4: a b: b c: c d: d [
	^ a
]

{ #category : 'examples' }
MtMeteorScoreFixture >> args5: a b: b c: c d: d e: e [
	^ a
]

{ #category : 'examples' }
MtMeteorScoreFixture >> excludedPrimitiveNestedSixLevels: x [
	<primitive: 'primitiveMtNoSuchPrimitive' module: 'MtNoSuchPlugin'>
	x > 0 ifTrue: [
		x > 1 ifTrue: [
			x > 2 ifTrue: [
				x > 3 ifTrue: [
					x > 4 ifTrue: [
						x > 5 ifTrue: [ ^ 6 ] ] ] ] ] ].
	^ 0
]
