"
I compute simple size metrics for a single class: how many methods and variables it defines on the instance side and on the class side, and how deep it sits in the inheritance chain, both overall and within its own project. I always measure a class, never a metaclass: given a metaclass, I measure its instance side.

Responsibility:
- Report the number of methods defined directly on a class (#numberOfMethods)
- Report the number of instance variables declared directly on a class (#numberOfVariables)
- Report how many superclasses stand above a class in its inheritance chain (#inheritanceDepth)
- Report how many of those superclasses, going up without a gap, belong to the class's own project (#depthInProject)
- Report the number of class-side methods defined directly on a class (#numberOfClassMethods)
- Report the number of class variables declared directly on a class (#numberOfClassVariables)
- Report the number of class instance variables declared directly on a class (#numberOfClassInstanceVariables)
- Collect all of the above into an MtMetricsResults of type #class (#collectAll, inherited from MtMetrics)

Collaborators:
- Class: the subject being measured; its metaclass (#classSide) supplies the class-side methods and class instance variables
- Package: the packages of the class and its superclasses decide which project each belongs to (#depthInProject)
- MtMetricsResults: created with our #resultsType (#class) and #subject

Public API and Key Messages:
- MtClassMetrics class >> on: aClass - creates a metrics instance for aClass (a metaclass is replaced by its instance side)
- #numberOfMethods - number of locally defined methods (inherited methods are not counted)
- #numberOfVariables - number of locally declared instance variables (inherited instance variables are not counted)
- #inheritanceDepth - number of superclasses above the class, i.e. aClass allSuperclasses size
- #depthInProject - number of superclasses counted upward while each one's package is in the same project as the class's package; counting stops at the first superclass from another project or without a package, and a class without a package answers 0 (e.g. WAComponent -> WAPresenter, WAPainter, WAObject are Seaside, GRObject is Grease, so 3)
- MtClassMetrics class >> projectNameOf: aPackageName - the project of a package: the name up to the first hyphen, or the whole name if it has none ('Seaside-Core' -> 'Seaside', 'Kernel' -> 'Kernel')
- #numberOfClassMethods - number of locally defined class-side methods
- #numberOfClassVariables - number of locally declared class variables (e.g. Foo in #classVars)
- #numberOfClassInstanceVariables - number of locally declared class instance variables
- #subject - the measured Class (always the instance side)
- #collectAll - an MtMetricsResults (type #class) holding {metric selector -> value} for every metric above

Example:
  metrics := MtClassMetrics on: OrderedCollection.
  metrics numberOfMethods.
  metrics numberOfVariables.
  metrics inheritanceDepth.
  metrics depthInProject.
  metrics numberOfClassMethods.
  metrics numberOfClassVariables.
  metrics numberOfClassInstanceVariables.
  metrics collectAll.

Passing a metaclass measures its instance side, so (MtClassMetrics on: Point class) is the same as (MtClassMetrics on: Point).

Internal Representation:
- targetClass - the Class being measured (always the instance side)
"
Class {
	#name : 'MtClassMetrics',
	#superclass : 'MtMetrics',
	#instVars : [
		'targetClass'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtClassMetrics class >> on: aClass [
	^ self new
		targetClass: aClass instanceSide;
		yourself
]

{ #category : 'accessing' }
MtClassMetrics class >> projectNameOf: aPackageName [
	"Answer the project a package belongs to: the part of its name before the first hyphen, or the whole name if it has none ('Seaside-Core' -> 'Seaside', 'Kernel' -> 'Kernel')."

	^ aPackageName asString copyUpTo: $-
]

{ #category : 'private' }
MtClassMetrics class >> projectNameOfPackage: aPackageOrNil [
	"Answer the project of aPackageOrNil, or nil when the class has no package."

	^ aPackageOrNil ifNotNil: [ :package | self projectNameOf: package name ]
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfMethods [
	^ self targetClass selectors size
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfVariables [
	^ self targetClass instVarNames size
]

{ #category : 'metrics' }
MtClassMetrics >> inheritanceDepth [
	^ self targetClass allSuperclasses size
]

{ #category : 'metrics' }
MtClassMetrics >> depthInProject [
	| project depth current |
	project := self class projectNameOfPackage: self targetClass package.
	project ifNil: [ ^ 0 ].
	depth := 0.
	current := self targetClass superclass.
	[ current notNil and: [ (self class projectNameOfPackage: current package) = project ] ]
		whileTrue: [
			depth := depth + 1.
			current := current superclass ].
	^ depth
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfClassMethods [
	^ self targetClass class selectors size
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfClassVariables [
	^ self targetClass classVarNames size
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfClassInstanceVariables [
	^ self targetClass class instVarNames size
]

{ #category : 'accessing' }
MtClassMetrics >> targetClass [
	^ targetClass
]

{ #category : 'accessing' }
MtClassMetrics >> subject [
	^ self targetClass
]

{ #category : 'private' }
MtClassMetrics >> targetClass: aClass [
	targetClass := aClass
]

{ #category : 'constants' }
MtClassMetrics >> resultsType [
	^ #class
]
