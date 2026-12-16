"
I am a fixture trait used by MtClassMetricsFixtureTraitUser to verify how MtClassMetrics classifies trait-provided methods. I define two instance methods: #traitMethod, which my user takes as is (a trait method), and #overriddenTraitMethod, which my user overrides (so it counts as the user's own method).
"
Trait {
	#name : 'MtClassMetricsFixtureTrait',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtClassMetricsFixtureTrait >> overriddenTraitMethod [
	^ #trait
]

{ #category : 'examples' }
MtClassMetricsFixtureTrait >> traitMethod [
	^ #trait
]
