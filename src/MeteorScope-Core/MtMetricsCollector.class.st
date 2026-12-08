"
I collect every metric for each package whose name matches a wildcard pattern, for every class in it, and for every method it owns, and keep the results as a tree of MtMetricsResults: package -> class -> method.

Responsibility:
- Find the packages whose names match a case-insensitive #match:-style pattern (* matches any sequence, # any single character)
- Collect package, class and method results with MtMetrics >> #collectAll, and link them via MtMetricsResults >> #addChild:
- Answer the tree (#packageResults) and flat lists (#allClassResults, #allMethodResults) for later aggregation
- Extended classes: a class the package only extends is included. Its results are those of MtClassMetrics, which counts the methods of the class's own package as #numberOfMethods / #numberOfClassMethods and other packages' extensions as #numberOfForeignExtensionMethods / #numberOfForeignExtensionClassMethods, but its children are only the methods this package owns, so its children size may differ from the class's method counts. Likewise, methods other packages add to a class this package defines are not its children.
- Class side: class-side methods are children of the instance-side class result. There are no metaclass results.
- Traits: methods a class gets from a trait are counted by its class metrics as #numberOfTraitMethods / #numberOfTraitClassMethods (not #numberOfMethods / #numberOfClassMethods) and are not its children, since the trait's package owns them
- A class in several matched packages appears once per package in #allClassResults
- Each package is collected once, even if given more than once

Ordering: packages are sorted by name, classes are sorted by name, and methods come instance side first, then class side, each sorted by selector.

Collaborators:
- PackageOrganizer: supplies the packages to match
- Package: supplies #definedOrExtendedClasses and #methodsForClass:
- MtPackageMetrics, MtClassMetrics, MtMethodMetrics: compute each node via #collectAll
- MtMetricsResults: the tree nodes, linked with #addChild:

Public API and Key Messages:
- MtMetricsCollector class >> packageNameMatches: aPattern - creates a collector that has collected every package matching aPattern
- #collectPackagesMatching: aPattern - collects the packages matching aPattern, replacing earlier results
- #collectPackages: aCollectionOfPackages - collects the given packages (duplicates ignored), replacing earlier results
- #resultsForClass: aClass in: aPackage - one class result (a metaclass is replaced by its instance side) whose children are the methods aPackage owns on that class, in the same order as in a collected tree; it does not change #packageResults. MtMeteorScorer uses it to score a single class within its own package
- #packageResults - one MtMetricsResults (type #package) per collected package, sorted by package name; empty before collecting
- #allClassResults - the class results of all packages (the children of the package results)
- #allMethodResults - the method results of all classes (the children of the class results)

Example:
  collector := MtMetricsCollector packageNameMatches: 'MeteorScope-*'.
  collector packageResults first subject. ""a Package""
  collector allClassResults first children. ""its method results""
  (collector allMethodResults detectMax: [ :each | each at: #linesOfCode ]) subject.

Internal Representation:
- packageResults - an OrderedCollection of package-type MtMetricsResults sorted by package name, empty before collecting
"
Class {
	#name : 'MtMetricsCollector',
	#superclass : 'Object',
	#instVars : [
		'packageResults'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtMetricsCollector class >> packageNameMatches: aPattern [
	^ self new
		collectPackagesMatching: aPattern;
		yourself
]

{ #category : 'accessing' }
MtMetricsCollector >> allClassResults [
	^ self packageResults flatCollect: [ :each | each children ]
]

{ #category : 'accessing' }
MtMetricsCollector >> allMethodResults [
	^ self allClassResults flatCollect: [ :each | each children ]
]

{ #category : 'private' }
MtMetricsCollector >> classesOf: aPackage [
	^ aPackage definedOrExtendedClasses asArray sorted: [ :a :b | a name <= b name ]
]

{ #category : 'actions' }
MtMetricsCollector >> collectPackages: aCollectionOfPackages [
	self packageResults: ((aCollectionOfPackages asSet sorted: [ :a :b | a name <= b name ])
		asOrderedCollection collect: [ :each | self resultsForPackage: each ])
]

{ #category : 'actions' }
MtMetricsCollector >> collectPackagesMatching: aPattern [
	self collectPackages: (self packagesMatching: aPattern)
]

{ #category : 'initialization' }
MtMetricsCollector >> initialize [
	super initialize.
	packageResults := OrderedCollection new
]

{ #category : 'private' }
MtMetricsCollector >> methodsOf: aClass in: aPackage [
	^ (self sortedBySelector: (aPackage methodsForClass: aClass))
		, (self sortedBySelector: (aPackage methodsForClass: aClass classSide))
]

{ #category : 'accessing' }
MtMetricsCollector >> packageResults [
	^ packageResults
]

{ #category : 'private' }
MtMetricsCollector >> packageResults: aCollectionOfResults [
	packageResults := aCollectionOfResults
]

{ #category : 'private' }
MtMetricsCollector >> packagesMatching: aPattern [
	^ self packageOrganizer packages select: [ :each | aPattern match: each name ]
]

{ #category : 'accessing' }
MtMetricsCollector >> resultsForClass: aClass in: aPackage [
	"Answer the class results of aClass (a metaclass is replaced by its instance side) whose children are the methods aPackage owns on it. My #packageResults are left as they are."

	| class results |
	class := aClass instanceSide.
	results := (MtClassMetrics on: class) collectAll.
	(self methodsOf: class in: aPackage) do: [ :each |
		results addChild: (MtMethodMetrics on: each) collectAll ].
	^ results
]

{ #category : 'private' }
MtMetricsCollector >> resultsForPackage: aPackage [
	| results |
	results := (MtPackageMetrics on: aPackage) collectAll.
	(self classesOf: aPackage) do: [ :each |
		results addChild: (self resultsForClass: each in: aPackage) ].
	^ results
]

{ #category : 'private' }
MtMetricsCollector >> sortedBySelector: methods [
	^ methods asArray sorted: [ :a :b | a selector <= b selector ]
]
