"
I compute simple size metrics for a single class: how many methods and variables it defines on the instance side and on the class side, and how deep it sits in the inheritance chain. I always measure a class, never a metaclass: given a metaclass, I measure its instance side.

Responsibility:
- Report the number of methods defined directly on a class (#numberOfMethods)
- Report the number of instance variables declared directly on a class (#numberOfVariables)
- Report how many superclasses stand above a class in its inheritance chain (#inheritanceDepth)
- Report the number of class-side methods defined directly on a class (#numberOfClassMethods)
- Report the number of class variables declared directly on a class (#numberOfClassVariables)
- Report the number of class instance variables declared directly on a class (#numberOfClassInstanceVariables)
- Collect all of the above into an MtMetricsResults of type #class (#collectAll, inherited from MtMetrics)
- Tell whether a class is excluded from scoring as a whole (#isExcludedFromScore, #exclusionReasons): FFI type classes, i.e. subclasses of ExternalStructure or FFIEnumeration
- Tell whether a class is a SharedPool subclass (#isSharedPool), whose class-side state is exempt from scoring while the class itself is still scored
- These are 'testing' messages, not metrics, so #collectAll leaves them out

Collaborators:
- Class: the subject being measured; its metaclass (#classSide) supplies the class-side methods and class instance variables
- ExternalStructure, FFIEnumeration: the default FFI type roots, looked up by name so that I also work in images without FFI
- SharedPool: the superclass of shared pools
- MtMetricsResults: created with our #resultsType (#class) and #subject

Public API and Key Messages:
- MtClassMetrics class >> on: aClass - creates a metrics instance for aClass (a metaclass is replaced by its instance side)
- #numberOfMethods - number of locally defined methods (inherited methods are not counted)
- #numberOfVariables - number of locally declared instance variables (inherited instance variables are not counted)
- #inheritanceDepth - number of superclasses above the class, i.e. aClass allSuperclasses size
- #numberOfClassMethods - number of locally defined class-side methods
- #numberOfClassVariables - number of locally declared class variables (e.g. Foo in #classVars)
- #numberOfClassInstanceVariables - number of locally declared class instance variables
- #subject - the measured Class (always the instance side)
- #collectAll - an MtMetricsResults (type #class) holding {metric selector -> value} for every metric above
- #isFFIType - true if the class inherits from any of #ffiTypeRoots (the roots themselves are not FFI types)
- #isSharedPool - true if the class inherits from SharedPool
- #exclusionReasons - #(#ffiType) for an FFI type class, otherwise empty (a shared pool is only partially exempt, so it is not listed)
- #isExcludedFromScore - true if any class-level exclusion rule applies
- #ffiTypeRoots / #ffiTypeRoots: - the classes whose subclasses count as FFI types; defaults to ExternalStructure and FFIEnumeration when they exist

Example:
  metrics := MtClassMetrics on: OrderedCollection.
  metrics numberOfMethods.
  metrics numberOfVariables.
  metrics inheritanceDepth.
  metrics numberOfClassMethods.
  metrics numberOfClassVariables.
  metrics numberOfClassInstanceVariables.
  metrics collectAll.
  metrics isExcludedFromScore.
  metrics isSharedPool.

Passing a metaclass measures its instance side, so (MtClassMetrics on: Point class) is the same as (MtClassMetrics on: Point).

Internal Representation:
- targetClass - the Class being measured (always the instance side)
- ffiTypeRoots - the FFI type root classes; nil until first used, then the defaults unless set with #ffiTypeRoots:
"
Class {
	#name : 'MtClassMetrics',
	#superclass : 'MtMetrics',
	#instVars : [
		'targetClass',
		'ffiTypeRoots'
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

{ #category : 'testing' }
MtClassMetrics >> isFFIType [
	^ self ffiTypeRoots anySatisfy: [ :each |
		  self targetClass inheritsFrom: each ]
]

{ #category : 'testing' }
MtClassMetrics >> isSharedPool [
	^ self targetClass inheritsFrom: SharedPool
]

{ #category : 'testing' }
MtClassMetrics >> exclusionReasons [
	^ self isFFIType
		  ifTrue: [ #( #ffiType ) ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'testing' }
MtClassMetrics >> isExcludedFromScore [
	^ self exclusionReasons notEmpty
]

{ #category : 'accessing' }
MtClassMetrics >> ffiTypeRoots [
	^ ffiTypeRoots ifNil: [ ffiTypeRoots := self defaultFFITypeRoots ]
]

{ #category : 'accessing' }
MtClassMetrics >> ffiTypeRoots: aCollectionOfClasses [
	ffiTypeRoots := aCollectionOfClasses
]

{ #category : 'constants' }
MtClassMetrics >> ffiTypeRootNames [
	^ #( #ExternalStructure #FFIEnumeration )
]

{ #category : 'private' }
MtClassMetrics >> defaultFFITypeRoots [
	^ self ffiTypeRootNames
		  select: [ :each | Smalltalk globals includesKey: each ]
		  thenCollect: [ :each | Smalltalk globals at: each ]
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
