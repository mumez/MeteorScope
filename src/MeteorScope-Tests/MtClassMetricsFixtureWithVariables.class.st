"
I am a fixture class with a fixed, known shape (3 instance variables, 2 methods) used to verify MtClassMetrics against a stable target instead of a built-in class whose method/variable counts could change across Pharo versions.
"
Class {
	#name : 'MtClassMetricsFixtureWithVariables',
	#superclass : 'Object',
	#instVars : [
		'a',
		'b',
		'c'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'accessing' }
MtClassMetricsFixtureWithVariables >> a [
	^ a
]

{ #category : 'accessing' }
MtClassMetricsFixtureWithVariables >> b [
	^ b
]
