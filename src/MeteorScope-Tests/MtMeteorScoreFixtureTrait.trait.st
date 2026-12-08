"
I am a fixture trait used by MtMeteorScoreFixtureTraitUser. My only method is nested six blocks deep, so it would make the class's nestingDepth item high risk if MtMeteorClassScorer wrongly scored trait-provided methods. MtMeteorClassScorer must also refuse to score me, since traits are excluded from the meteor score.
"
Trait {
	#name : 'MtMeteorScoreFixtureTrait',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtMeteorScoreFixtureTrait >> traitNestedSixLevels: x [
	x > 0 ifTrue: [
		x > 1 ifTrue: [
			x > 2 ifTrue: [
				x > 3 ifTrue: [
					x > 4 ifTrue: [
						x > 5 ifTrue: [ ^ 6 ] ] ] ] ] ].
	^ 0
]
