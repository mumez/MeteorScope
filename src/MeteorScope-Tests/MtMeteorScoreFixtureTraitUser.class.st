"
I am a fixture class that uses MtMeteorScoreFixtureTrait, used to verify that MtMeteorClassScorer leaves trait-provided methods out of the method items: the trait's #traitNestedSixLevels: (nesting depth 6) must not produce a nestingDepth item, and only my own #ownMethod is a target method.

Using a trait also installs the TraitedClass methods on my class side; they come from a trait too, so they are not target methods either, and MtClassMetrics counts them in numberOfTraitClassMethods rather than numberOfClassMethods, so they do not count toward totalMethods.
"
Class {
	#name : 'MtMeteorScoreFixtureTraitUser',
	#superclass : 'Object',
	#traits : 'MtMeteorScoreFixtureTrait',
	#classTraits : 'MtMeteorScoreFixtureTrait classTrait',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtMeteorScoreFixtureTraitUser >> ownMethod [
	^ self traitNestedSixLevels: 1
]
