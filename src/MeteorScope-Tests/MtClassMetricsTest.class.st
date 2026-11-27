"
I verify that MtClassMetrics correctly counts the methods and instance variables defined directly on a class, including when given a metaclass to count class-side methods and class instance variables, and correctly reports inheritance depth across a known inheritance chain.
"
Class {
	#name : 'MtClassMetricsTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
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

{ #category : 'tests' }
MtClassMetricsTest >> testInheritanceDepthAtChainRoot [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureInheritanceLevel1.
	self assert: metrics inheritanceDepth equals: 2
]

{ #category : 'tests' }
MtClassMetricsTest >> testInheritanceDepthOneLevelDeeper [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureInheritanceLevel2.
	self assert: metrics inheritanceDepth equals: 3
]

{ #category : 'tests' }
MtClassMetricsTest >> testInheritanceDepthTwoLevelsDeeper [
	| metrics |
	metrics := MtClassMetrics on: MtClassMetricsFixtureInheritanceLevel3.
	self assert: metrics inheritanceDepth equals: 4
]
