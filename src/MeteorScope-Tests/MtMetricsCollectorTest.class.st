"
I verify that MtMetricsCollector builds a tree of MtMetricsResults (package -> class -> method) for the packages whose names match a pattern.

Most tests collect the MeteorScope-Tests-PackageFixture package, which defines MtPackageMetricsFixtureA (2 instance-side methods, 1 class-side method) and MtPackageMetricsFixtureB (1 method), and extends MtPackageMetricsFixtureExtensionTargetA on both sides (2 instance-side methods, 1 class-side method) and MtPackageMetricsFixtureExtensionTargetB on the instance side. Tests that also match MeteorScope-Tests never assert exact counts for it, because that package grows as tests are added.
"
Class {
	#name : 'MtMetricsCollectorTest',
	#superclass : 'TestCase',
	#instVars : [
		'collector'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMetricsCollectorTest >> assertSubjectsOf: aCollectionOfResults areIdenticalTo: anArray [
	self assert: aCollectionOfResults size equals: anArray size.
	aCollectionOfResults with: anArray do: [ :results :expected |
		self assert: results subject identicalTo: expected ]
]

{ #category : 'private' }
MtMetricsCollectorTest >> classResultsNamed: aSymbol inPackageNamed: aPackageName [
	^ self classResultsNamed: aSymbol in: (self packageResultsNamed: aPackageName)
]

{ #category : 'private' }
MtMetricsCollectorTest >> classResultsNamed: aSymbol [
	^ self classResultsNamed: aSymbol in: self collector packageResults first
]

{ #category : 'private' }
MtMetricsCollectorTest >> classResultsNamed: aSymbol in: aPackageResults [
	^ aPackageResults children detect: [ :each | each subject name = aSymbol ]
]

{ #category : 'private' }
MtMetricsCollectorTest >> packageResultsNamed: aSymbol [
	^ self collector packageResults detect: [ :each | each subject name = aSymbol ]
]

{ #category : 'accessing' }
MtMetricsCollectorTest >> collector [
	^ collector
]

{ #category : 'accessing' }
MtMetricsCollectorTest >> collector: aCollector [
	collector := aCollector
]

{ #category : 'running' }
MtMetricsCollectorTest >> setUp [
	super setUp.
	self collector: (MtMetricsCollector packageNameMatches: 'MeteorScope-Tests-PackageFixture')
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testAllClassResults [
	self assert: self collector allClassResults size equals: 4.
	self
		assert: self collector allClassResults asArray
		equals: self collector packageResults first children asArray
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testClassResultsAreSortedChildrenOfPackage [
	| children |
	children := self collector packageResults first children.
	self
		assert: (children collect: [ :each | each subject name ]) asArray
		equals: #( #MtPackageMetricsFixtureA #MtPackageMetricsFixtureB
			   #MtPackageMetricsFixtureExtensionTargetA
			   #MtPackageMetricsFixtureExtensionTargetB ).
	self assert: (children allSatisfy: [ :each | each type = #class ])
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testClassSideMethodsGoUnderInstanceSideClass [
	| fixtureA targetA |
	self deny: (self collector allClassResults anySatisfy: [ :each | each subject isMeta ]).
	fixtureA := self classResultsNamed: #MtPackageMetricsFixtureA.
	self
		assert: fixtureA children last subject methodClass
		identicalTo: MtPackageMetricsFixtureA class.
	targetA := self classResultsNamed: #MtPackageMetricsFixtureExtensionTargetA.
	self assert: (targetA children anySatisfy: [ :each |
			 each subject == (MtPackageMetricsFixtureExtensionTargetA class >> #classSideExtension) ])
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testCollectPackageWithoutClasses [
	| results |
	self collector collectPackages: { (Package named: 'MtNoSuchEmptyPackageZZZ') }.
	self assert: self collector packageResults size equals: 1.
	results := self collector packageResults first.
	self assert: (results at: #numberOfClasses) equals: 0.
	self assert: results children isEmpty.
	self assert: self collector allClassResults isEmpty.
	self assert: self collector allMethodResults isEmpty
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testCollectPackagesIgnoresDuplicates [
	| package |
	package := 'MeteorScope-Tests-PackageFixture' asPackage.
	self collector collectPackages: { package. package }.
	self assert: self collector packageResults size equals: 1.
	self assert: self collector allClassResults size equals: 4.
	self assert: self collector allMethodResults size equals: 8
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testCollectPackagesReplacesResults [
	self collector collectPackages: #(  ).
	self assert: self collector packageResults isEmpty.
	self assert: self collector allClassResults isEmpty.
	self assert: self collector allMethodResults isEmpty
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testDefinedClassResults [
	| fixtureA |
	fixtureA := self classResultsNamed: #MtPackageMetricsFixtureA.
	self
		assert: fixtureA resultDict
		equals: (Dictionary newFrom: {
					 (#numberOfMethods -> 2).
					 (#numberOfVariables -> 0).
					 (#inheritanceDepth -> 2).
					 (#depthInProject -> 0).
					 (#numberOfClassMethods -> 1).
					 (#numberOfClassVariables -> 0).
					 (#numberOfClassInstanceVariables -> 0).
					 (#numberOfTraitMethods -> 0).
					 (#numberOfTraitClassMethods -> 0).
					 (#numberOfForeignExtensionMethods -> 0).
					 (#numberOfForeignExtensionClassMethods -> 0).
					 (#numberOfTraitVariables -> 0).
					 (#numberOfTraitClassInstanceVariables -> 0) }).
	self assertSubjectsOf: fixtureA children areIdenticalTo: {
			(MtPackageMetricsFixtureA >> #fourLineMethod:).
			(MtPackageMetricsFixtureA >> #twoLineMethod).
			(MtPackageMetricsFixtureA class >> #classMethod) }
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testExtendedClassSeparatesForeignExtensions [
	| inTests inFixture |
	self collector: (MtMetricsCollector packageNameMatches: 'MeteorScope-Tests*').
	inTests := self
		           classResultsNamed: #MtPackageMetricsFixtureExtensionTargetA
		           inPackageNamed: #'MeteorScope-Tests'.
	self assert: (inTests at: #numberOfMethods) equals: 0.
	self assert: (inTests at: #numberOfClassMethods) equals: 0.
	self assert: (inTests at: #numberOfForeignExtensionMethods) equals: 2.
	self assert: (inTests at: #numberOfForeignExtensionClassMethods) equals: 1.
	self assert: inTests children isEmpty.
	inFixture := self
		             classResultsNamed: #MtPackageMetricsFixtureExtensionTargetA
		             inPackageNamed: #'MeteorScope-Tests-PackageFixture'.
	self assert: inFixture children size equals: 3
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testExtendedClassAppearsOncePerPackage [
	self collector: (MtMetricsCollector packageNameMatches: 'MeteorScope-Tests*').
	self
		assert: (self collector allClassResults count: [ :each |
				 each subject == MtPackageMetricsFixtureExtensionTargetA ])
		equals: 2
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testExtendedClassOwnsOnlyPackageMethods [
	self
		assertSubjectsOf: (self classResultsNamed: #MtPackageMetricsFixtureExtensionTargetA) children
		areIdenticalTo: {
				(MtPackageMetricsFixtureExtensionTargetA >> #argsExtension:b:c:d:).
				(MtPackageMetricsFixtureExtensionTargetA >> #instanceSideExtension).
				(MtPackageMetricsFixtureExtensionTargetA class >> #classSideExtension) }.
	self
		assertSubjectsOf: (self classResultsNamed: #MtPackageMetricsFixtureExtensionTargetB) children
		areIdenticalTo: { (MtPackageMetricsFixtureExtensionTargetB >> #instanceSideExtension) }
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testResultsForClassInPackage [
	| results |
	results := MtMetricsCollector new
		           resultsForClass: MtPackageMetricsFixtureA
		           in: MtPackageMetricsFixtureA package.
	self assert: results type equals: #class.
	self assert: results subject identicalTo: MtPackageMetricsFixtureA.
	self
		assertSubjectsOf: results children
		areIdenticalTo: ((self classResultsNamed: #MtPackageMetricsFixtureA) children collect: [ :each | each subject ]) asArray
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testResultsForExtendedClassInPackage [
	self
		assertSubjectsOf: (MtMetricsCollector new
				 resultsForClass: MtPackageMetricsFixtureExtensionTargetA
				 in: MtPackageMetricsFixtureA package) children
		areIdenticalTo: {
				(MtPackageMetricsFixtureExtensionTargetA >> #argsExtension:b:c:d:).
				(MtPackageMetricsFixtureExtensionTargetA >> #instanceSideExtension).
				(MtPackageMetricsFixtureExtensionTargetA class >> #classSideExtension) }.
	self assert: (MtMetricsCollector new
			 resultsForClass: MtPackageMetricsFixtureExtensionTargetA
			 in: MtPackageMetricsFixtureExtensionTargetA package) children isEmpty
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testResultsForClassNormalizesMetaclass [
	| results |
	results := MtMetricsCollector new
		           resultsForClass: MtPackageMetricsFixtureA class
		           in: MtPackageMetricsFixtureA package.
	self assert: results subject identicalTo: MtPackageMetricsFixtureA.
	self assert: results children size equals: 3
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testResultsForClassDoesNotChangePackageResults [
	| collectorBefore |
	collectorBefore := self collector packageResults copy.
	self collector resultsForClass: MtPackageMetricsFixtureB in: MtPackageMetricsFixtureB package.
	self assert: self collector packageResults equals: collectorBefore
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testMethodLinesOfCodeSumToPackageLinesOfCode [
	| sum |
	sum := self collector allMethodResults
		       inject: 0
		       into: [ :total :each | total + (each at: #linesOfCode) ].
	self assert: sum equals: 18.
	self assert: sum equals: (self collector packageResults first at: #linesOfCode)
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testMethodResults [
	| methodResults |
	methodResults := self collector allMethodResults.
	self assert: methodResults size equals: 8.
	self assert: (methodResults allSatisfy: [ :each | each type = #method ]).
	self
		assert: (methodResults collect: [ :each | each subject ]) asSet
		equals: 'MeteorScope-Tests-PackageFixture' asPackage methods asSet
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testMethodResultsDict [
	| fourLine |
	fourLine := self collector allMethodResults detect: [ :each |
		            each subject == (MtPackageMetricsFixtureA >> #fourLineMethod:) ].
	self
		assert: fourLine resultDict
		equals: (Dictionary newFrom: {
					 (#linesOfCode -> 4).
					 (#numberOfArguments -> 1).
					 (#numberOfTemporaryVariables -> 1).
					 (#nestingDepth -> 0).
					 (#numberOfIfTrueIfFalse -> 0).
					 (#inheritedVariables -> Dictionary new) })
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testMethodResultsHaveNoChildren [
	self assert: (self collector allMethodResults allSatisfy: [ :each | each children isEmpty ])
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testPackageNameMatchesIsCaseInsensitive [
	self collector: (MtMetricsCollector packageNameMatches: 'meteorscope-tests-PACKAGEFIXTURE').
	self assert: self collector packageResults size equals: 1.
	self
		assert: self collector packageResults first subject
		identicalTo: 'MeteorScope-Tests-PackageFixture' asPackage
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testNewCollectorHasNoResults [
	self collector: MtMetricsCollector new.
	self assert: self collector packageResults isEmpty
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testPackageNameMatchesNothing [
	self collector: (MtMetricsCollector packageNameMatches: 'NoSuchPackageZZZ-*').
	self assert: self collector packageResults isEmpty.
	self assert: self collector allClassResults isEmpty.
	self assert: self collector allMethodResults isEmpty
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testPackageNameMatchesWildcard [
	self collector: (MtMetricsCollector packageNameMatches: 'MeteorScope-Tests*').
	self
		assert: (self collector packageResults collect: [ :each | each subject name ]) asArray
		equals: #( #'MeteorScope-Tests' #'MeteorScope-Tests-PackageFixture' #'MeteorScope-Tests-ReporterFixture' )
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testPackageResults [
	| results |
	results := self collector packageResults first.
	self assert: results type equals: #package.
	self
		assert: results resultDict
		equals: (Dictionary newFrom: {
					 (#linesOfCode -> 18).
					 (#numberOfClasses -> 4).
					 (#numberOfMethods -> 8).
					 (#numberOfExtendedClasses -> 2).
					 (#numberOfExtensionMethods -> 4) }).
	self assert: results children size equals: 4
]

{ #category : 'tests' }
MtMetricsCollectorTest >> testPackageNameMatchesSingleCharacterWildcard [
	self collector: (MtMetricsCollector packageNameMatches: 'MeteorScope-Tests-PackageFixtur#').
	self
		assert: (self collector packageResults collect: [ :each | each subject name ]) asArray
		equals: #( #'MeteorScope-Tests-PackageFixture' ).
	self collector: (MtMetricsCollector packageNameMatches: 'MeteorScope-Tests-PackageFixtur#e').
	self assert: self collector packageResults isEmpty
]
