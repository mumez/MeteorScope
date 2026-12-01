"
I hold the results of MtMetrics >> #collectAll: what kind of subject was measured, and the value of each metric keyed by its selector.

Responsibility:
- Know the type of the measured subject (#package, #class or #method)
- Hold each metric's value keyed by the metric selector

Collaborators:
- MtMetrics: creates me via #for: and fills me with #at:put:; #for: takes my type from its #resultsType

Public API and Key Messages:
- MtMetricsResults class >> for: aMetrics - creates empty results whose type is aMetrics resultsType
- #type - #package, #class or #method
- #resultDict - a Dictionary like {#numberOfMethods -> 10}
- #at: aSelector - the value of one metric
- #at: aSelector put: aValue - records the value of one metric

Example:
  results := MtMetricsResults for: (MtClassMetrics on: OrderedCollection).
  results type. ""#class""
  results at: #numberOfMethods put: 10.
  results resultDict. ""a Dictionary(#numberOfMethods->10)""

Internal Representation:
- type - a Symbol naming the kind of subject measured (#package, #class or #method)
- resultDict - a Dictionary mapping metric selectors to their values
"
Class {
	#name : 'MtMetricsResults',
	#superclass : 'Object',
	#instVars : [
		'type',
		'resultDict'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtMetricsResults class >> for: aMetrics [
	^ self new type: aMetrics resultsType
]

{ #category : 'accessing' }
MtMetricsResults >> at: aSelector [
	^ self resultDict at: aSelector
]

{ #category : 'accessing' }
MtMetricsResults >> at: aSelector put: aValue [
	^ self resultDict at: aSelector put: aValue
]

{ #category : 'accessing' }
MtMetricsResults >> resultDict [
	^ resultDict ifNil: [ resultDict := Dictionary new ]
]

{ #category : 'accessing' }
MtMetricsResults >> type [
	^ type
]

{ #category : 'private' }
MtMetricsResults >> type: aSymbol [
	type := aSymbol
]
