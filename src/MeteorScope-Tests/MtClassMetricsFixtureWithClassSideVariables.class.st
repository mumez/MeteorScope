"
I am a fixture class with a fixed, known shape on the class side (2 class instance variables, 1 class-side method) used to verify that MtClassMetrics also works when given a metaclass (for example, passing `Point class` instead of `Point`).
"
Class {
	#name : 'MtClassMetricsFixtureWithClassSideVariables',
	#superclass : 'Object',
	#classInstVars : [
		'x',
		'y'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'accessing' }
MtClassMetricsFixtureWithClassSideVariables class >> x [
	^ x
]
