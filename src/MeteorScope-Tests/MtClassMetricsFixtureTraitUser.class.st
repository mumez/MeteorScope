"
I am a fixture class that uses MtClassMetricsFixtureTrait, used to verify that MtClassMetrics counts instance-side trait methods in #numberOfTraitMethods and counts a method overriding a trait method as the class's own.

My instance side has three methods: #ownMethod and #overriddenTraitMethod (which overrides the trait's) are my own, so #numberOfMethods is 2; #traitMethod comes from the trait, so #numberOfTraitMethods is 1.
"
Class {
	#name : 'MtClassMetricsFixtureTraitUser',
	#superclass : 'Object',
	#traits : 'MtClassMetricsFixtureTrait',
	#classTraits : 'MtClassMetricsFixtureTrait classTrait',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtClassMetricsFixtureTraitUser >> overriddenTraitMethod [
	^ #own
]

{ #category : 'examples' }
MtClassMetricsFixtureTraitUser >> ownMethod [
	^ #own
]
