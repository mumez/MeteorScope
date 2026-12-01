"
I am the abstract superclass of the metrics facades (MtPackageMetrics, MtClassMetrics, MtMethodMetrics). I collect every metric a subclass defines into a single MtMetricsResults.

Responsibility:
- Compute all metrics of the subject at once (#collectAll) by sending every message in the 'metrics' category
- Let each subclass name the type of its subject (#resultsType), used as the type of the results
- Let each subclass answer the object it measures (#subject), recorded in the results

Collaborators:
- MtMetricsResults: holds the collected values; takes its type from our #resultsType and its subject from our #subject
- Subclasses: define the metric messages in the 'metrics' category and implement #resultsType and #subject
- MtMetricsCollector: links our results into a package -> class -> method tree

Public API and Key Messages:
- #resultsType - the Symbol naming the kind of subject measured (#package, #class or #method)
- #subject - the Package, Class or CompiledMethod measured
- #collectAll - answers an MtMetricsResults holding the type, the subject and {metric selector -> value} for every metric in the 'metrics' category; it never fills the results' children, which MtMetricsCollector adds

Example:
  results := (MtClassMetrics on: OrderedCollection) collectAll.
  results type. ""#class""
  results subject. ""OrderedCollection""
  results at: #numberOfMethods.

Internal Representation:
- No state; subclasses hold the measured subject
"
Class {
	#name : 'MtMetrics',
	#superclass : 'Object',
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'actions' }
MtMetrics >> collectAll [
	| results |
	results := MtMetricsResults for: self.
	self metricSelectors do: [ :each | results at: each put: (self perform: each) ].
	^ results
]

{ #category : 'private' }
MtMetrics >> metricSelectors [
	^ self class allSelectorsInProtocol: #metrics
]

{ #category : 'constants' }
MtMetrics >> resultsType [
	self subclassResponsibility
]

{ #category : 'accessing' }
MtMetrics >> subject [
	self subclassResponsibility
]
