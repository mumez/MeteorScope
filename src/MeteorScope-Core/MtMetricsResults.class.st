"
I hold the results of MtMetrics >> #collectAll for one subject, and optionally the results of the subjects nested under it, forming a tree: package -> class -> method.

Responsibility:
- Know the type of the measured subject (#package, #class or #method) and the subject itself
- Hold each metric's value keyed by the metric selector
- Hold child results: class results under a package result, method results under a class result

Collaborators:
- MtMetrics: creates me via #for: and fills in my type, subject and metric values (#at:put:)
- MtMetricsCollector: links child results via #addChild:

Public API and Key Messages:
- MtMetricsResults class >> for: aMetrics - creates empty results whose type is aMetrics resultsType and whose subject is aMetrics subject
- #type - #package, #class or #method
- #subject - the measured Package, Class (always the instance side) or CompiledMethod
- #resultDict - a Dictionary like {#numberOfMethods -> 10}
- #at: aSelector - the value of one metric
- #at: aSelector put: aValue - records the value of one metric
- #children - the nested results, in the order they were added; empty unless an MtMetricsCollector filled them
- #addChild: aResults - appends aResults to my children and answers it

Example:
  results := (MtClassMetrics on: OrderedCollection) collectAll.
  results type. ""#class""
  results subject. ""OrderedCollection""
  results at: #numberOfMethods.
  results children. ""empty: #collectAll alone never fills children""

  classResults := (MtMetricsCollector packageNameMatches: 'MeteorScope-Core') allClassResults first.
  classResults children. ""the method results of the methods MeteorScope-Core owns on that class""

Internal Representation:
- type - a Symbol naming the kind of subject measured (#package, #class or #method)
- subject - the Package, Class or CompiledMethod measured
- resultDict - a Dictionary mapping metric selectors to their values
- children - an OrderedCollection of MtMetricsResults, or nil until first accessed
"
Class {
	#name : 'MtMetricsResults',
	#superclass : 'Object',
	#instVars : [
		'type',
		'subject',
		'resultDict',
		'children'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtMetricsResults class >> for: aMetrics [
	^ self new
		type: aMetrics resultsType;
		subject: aMetrics subject;
		yourself
]

{ #category : 'accessing' }
MtMetricsResults >> addChild: aResults [
	^ self children add: aResults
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
MtMetricsResults >> children [
	^ children ifNil: [ children := OrderedCollection new ]
]

{ #category : 'accessing' }
MtMetricsResults >> resultDict [
	^ resultDict ifNil: [ resultDict := Dictionary new ]
]

{ #category : 'accessing' }
MtMetricsResults >> subject [
	^ subject
]

{ #category : 'private' }
MtMetricsResults >> subject: anObject [
	subject := anObject
]

{ #category : 'accessing' }
MtMetricsResults >> type [
	^ type
]

{ #category : 'private' }
MtMetricsResults >> type: aSymbol [
	type := aSymbol
]
