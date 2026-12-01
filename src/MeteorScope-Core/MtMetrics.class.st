"
I am the abstract superclass of the metrics facades (MtPackageMetrics, MtClassMetrics, MtMethodMetrics). I collect every metric a subclass defines into a single MtMetricsResults.

Responsibility:
- Compute all metrics of the subject at once (#collectAll) by sending every message in the 'metrics' category
- Let each subclass name the type of its subject (#resultsType), used as the type of the results

Collaborators:
- MtMetricsResults: holds the collected values; takes its type from our #resultsType
- Subclasses: define the metric messages in the 'metrics' category and implement #resultsType

Public API and Key Messages:
- #resultsType - the Symbol naming the kind of subject measured (#package, #class or #method)
- #collectAll - answers an MtMetricsResults holding {metric selector -> value} for every metric in the 'metrics' category

Example:
  results := (MtClassMetrics on: OrderedCollection) collectAll.
  results type. ""#class""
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
