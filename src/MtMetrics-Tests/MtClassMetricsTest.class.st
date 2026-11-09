"
I verify that MtClassMetrics correctly counts the methods and instance variables defined directly on a class, including when given a metaclass to count class-side methods and class instance variables.
"
Class {
	#name : 'MtClassMetricsTest',
	#superclass : 'TestCase',
	#category : 'MtMetrics-Tests',
	#package : 'MtMetrics-Tests'
}

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfMethodsWithVariables [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithVariables.
	self assert: metrics numberOfMethods equals: 2
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfVariablesWithVariables [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithVariables.
	self assert: metrics numberOfVariables equals: 3
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfMethodsWhenEmpty [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureEmpty.
	self assert: metrics numberOfMethods equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfVariablesWhenEmpty [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureEmpty.
	self assert: metrics numberOfVariables equals: 0
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfMethodsOnClassSide [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables class.
	self assert: metrics numberOfMethods equals: 1
]

{ #category : 'tests' }
MtClassMetricsTest >> testNumberOfVariablesOnClassSide [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables class.
	self assert: metrics numberOfVariables equals: 2
]
