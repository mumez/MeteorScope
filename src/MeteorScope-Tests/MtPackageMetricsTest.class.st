"
I verify that MtPackageMetrics correctly measures the MeteorScope-Tests-PackageFixture package: its lines of code (extension methods included), its classes and methods on both sides (extensions included), and the classes it extends and the extension methods it adds on both sides.

The fixture package defines MtPackageMetricsFixtureA (2 instance-side methods of 2 and 4 lines, 1 class-side method of 2 lines) and MtPackageMetricsFixtureB (1 method of 2 lines). It extends MtPackageMetricsFixtureExtensionTargetA on both sides (2 instance-side methods, one of them with 4 arguments, and 1 class-side method) and MtPackageMetricsFixtureExtensionTargetB on the instance side, with 2-line methods.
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

{ #category : 'accessing' }
MtPackageMetricsTest >> metrics [
	^ metrics
]

{ #category : 'accessing' }
MtPackageMetricsTest >> metrics: aPackageMetrics [
	metrics := aPackageMetrics
]

{ #category : 'running' }
MtPackageMetricsTest >> setUp [
	super setUp.
	self metrics: (MtPackageMetrics on: 'MeteorScope-Tests-PackageFixture' asPackage)
]

{ #category : 'tests' }
MtPackageMetricsTest >> testLinesOfCode [
	self assert: self metrics linesOfCode equals: 18
]

{ #category : 'tests' }
MtPackageMetricsTest >> testNumberOfClasses [
	self assert: self metrics numberOfClasses equals: 4
]

{ #category : 'tests' }
MtPackageMetricsTest >> testNumberOfMethods [
	self assert: self metrics numberOfMethods equals: 8
]

{ #category : 'tests' }
MtPackageMetricsTest >> testNumberOfExtendedClasses [
	self assert: self metrics numberOfExtendedClasses equals: 2
]

{ #category : 'tests' }
MtPackageMetricsTest >> testNumberOfExtensionMethods [
	self assert: self metrics numberOfExtensionMethods equals: 4
]

{ #category : 'tests' }
MtPackageMetricsTest >> testCollectAll [
	| results |
	results := self metrics collectAll.
	self assert: results type equals: #package.
	self
		assert: results resultDict
		equals: (Dictionary newFrom: {
					 (#linesOfCode -> 18).
					 (#numberOfClasses -> 4).
					 (#numberOfMethods -> 8).
					 (#numberOfExtendedClasses -> 2).
					 (#numberOfExtensionMethods -> 4) })
]

{ #category : 'tests' }
MtPackageMetricsTest >> testCollectAllSetsSubject [
	| results |
	results := self metrics collectAll.
	self
		assert: results subject
		identicalTo: 'MeteorScope-Tests-PackageFixture' asPackage.
	self assert: results children isEmpty
]
