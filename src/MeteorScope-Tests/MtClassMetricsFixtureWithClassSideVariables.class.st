"
I am a fixture class with a fixed, known shape on the class side (3 class variables, 2 class instance variables, 1 class-side method; no instance variables or instance-side methods) used to verify MtClassMetrics' class-side metrics, and that MtClassMetrics measures the same class when given its metaclass.
"
Class {
	#name : 'MtClassMetricsFixtureWithClassSideVariables',
	#superclass : 'Object',
	#classVars : [
		'SharedA',
		'SharedB',
		'SharedC'
	],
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
