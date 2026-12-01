"
I verify that MtPackageMetrics correctly measures the MeteorScope-Tests-PackageFixture package: its lines of code (extension methods included), its classes and methods on both sides (extensions included), and the classes it extends and the extension methods it adds on both sides.

The fixture package defines MtPackageMetricsFixtureA (2 instance-side methods of 2 and 4 lines, 1 class-side method of 2 lines) and MtPackageMetricsFixtureB (1 method of 2 lines). It extends MtPackageMetricsFixtureExtensionTargetA on both sides and MtPackageMetricsFixtureExtensionTargetB on the instance side, with 2-line methods.
"
Class {
	#name : 'MtPackageMetricsTest',
	#superclass : 'TestCase',
	#instVars : [
		'metrics'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'running' }
MtPackageMetricsTest >> setUp [
	super setUp.
	metrics := MtPackageMetrics on: 'MeteorScope-Tests-PackageFixture' asPackage
]

{ #category : 'tests' }
MtPackageMetricsTest >> testLinesOfCode [
	self assert: metrics linesOfCode equals: 16
]

{ #category : 'tests' }
MtPackageMetricsTest >> testNumberOfClasses [
	self assert: metrics numberOfClasses equals: 4
]

{ #category : 'tests' }
MtPackageMetricsTest >> testNumberOfMethods [
	self assert: metrics numberOfMethods equals: 7
]

{ #category : 'tests' }
MtPackageMetricsTest >> testNumberOfExtendedClasses [
	self assert: metrics numberOfExtendedClasses equals: 2
]

{ #category : 'tests' }
MtPackageMetricsTest >> testNumberOfExtensionMethods [
	self assert: metrics numberOfExtensionMethods equals: 3
]

{ #category : 'tests' }
MtPackageMetricsTest >> testCollectAll [
	| results |
	results := metrics collectAll.
	self assert: results type equals: #package.
	self
		assert: results resultDict
		equals: (Dictionary newFrom: {
					 (#linesOfCode -> 16).
					 (#numberOfClasses -> 4).
					 (#numberOfMethods -> 7).
					 (#numberOfExtendedClasses -> 2).
					 (#numberOfExtensionMethods -> 3) })
]
