"
I compute simple size metrics for a single class: how many methods and variables it defines on the instance side and on the class side, and how deep it sits in the inheritance chain, both overall and within its own project. I always measure a class, never a metaclass: given a metaclass, I measure its instance side.

My method and variable counts cover only what the class's own package defines. Methods a trait provides, methods other packages add as extensions, and slots a trait provides are reported by separate metrics. Each method falls into exactly one group: a trait method from another package counts as a trait method, not as a foreign extension. So on each side, selectors size = own + trait + foreign extension methods, and instVarNames size = own + trait variables.

Responsibility:
- Report the number of methods the class's own package defines on a class, not counting trait-provided methods (#numberOfMethods); a method overriding a trait method counts
- Report the number of instance variables declared directly on a class, not counting trait-provided slots (#numberOfVariables)
- Report how many superclasses stand above a class in its inheritance chain (#inheritanceDepth)
- Report how many of those superclasses, going up without a gap, belong to the class's own project (#depthInProject)
- Report the number of class-side methods the class's own package defines, not counting trait-provided methods such as the TraitedClass methods a trait user gets (#numberOfClassMethods)
- Report the number of class variables declared directly on a class (#numberOfClassVariables)
- Report the number of class instance variables declared directly on a class, not counting trait-provided slots (#numberOfClassInstanceVariables)
- Report, per side, the methods a trait provides (#numberOfTraitMethods, #numberOfTraitClassMethods), the extension methods other packages add (#numberOfForeignExtensionMethods, #numberOfForeignExtensionClassMethods), and the slots a trait provides (#numberOfTraitVariables, #numberOfTraitClassInstanceVariables)
- Collect all of the above into an MtMetricsResults of type #class (#collectAll, inherited from MtMetrics)
- Tell whether a class is excluded from scoring as a whole (#isExcludedFromScore, #exclusionReasons): FFI type classes, i.e. subclasses of ExternalStructure or FFIEnumeration
- Tell whether a class is a SharedPool subclass (#isSharedPool), whose class-side state is exempt from scoring while the class itself is still scored
- Tell whether a method is one of the class's own methods (#isOwnMethod:), the criterion behind #numberOfMethods / #numberOfClassMethods
- These are 'testing' messages, not metrics, so #collectAll leaves them out

Collaborators:
- Class: the subject being measured; its metaclass (#classSide) supplies the class-side methods and class instance variables
- CompiledMethod: #isFromTrait and #package classify each method as own, trait or foreign extension
- TraitComposition: #slots names the slots each side gets from its traits (on the class side it also lists the slots of Class itself, so they are matched by name)
- ExternalStructure, FFIEnumeration: the default FFI type roots, looked up by name so that I also work in images without FFI
- SharedPool: the superclass of shared pools
- Package: the class's package decides which methods are its own; the packages of the class and its superclasses decide which project each belongs to (#depthInProject)
- MtMetricsResults: created with our #resultsType (#class) and #subject

Public API and Key Messages:
- MtClassMetrics class >> on: aClass - creates a metrics instance for aClass (a metaclass is replaced by its instance side)
- #numberOfMethods - number of instance-side methods whose package is the class's package and that do not come from a trait (inherited methods are not counted); a class without a package is compared as is (see #isOwnMethod:)
- #numberOfVariables - number of locally declared instance variables, trait slots excluded (inherited instance variables are not counted)
- #inheritanceDepth - number of superclasses above the class, i.e. aClass allSuperclasses size
- #depthInProject - number of superclasses counted upward while each one's package is in the same project as the class's package; counting stops at the first superclass from another project or without a package, and a class without a package answers 0 (e.g. WAComponent -> WAPresenter, WAPainter, WAObject are Seaside, GRObject is Grease, so 3)
- MtClassMetrics class >> projectNameOf: aPackageName - the project of a package: the name up to the first hyphen, or the whole name if it has none ('Seaside-Core' -> 'Seaside', 'Kernel' -> 'Kernel')
- #numberOfClassMethods - number of class-side methods whose package is the class's package and that do not come from a trait
- #numberOfClassVariables - number of locally declared class variables (e.g. Foo in #classVars)
- #numberOfClassInstanceVariables - number of locally declared class instance variables, trait slots excluded
- #numberOfTraitMethods / #numberOfTraitClassMethods - number of instance-side / class-side methods that come from a trait (whatever their package)
- #numberOfForeignExtensionMethods / #numberOfForeignExtensionClassMethods - number of instance-side / class-side methods from another package that do not come from a trait
- #numberOfTraitVariables / #numberOfTraitClassInstanceVariables - number of instance-side / class-side slots that come from the trait composition
- #subject - the measured Class (always the instance side)
- #collectAll - an MtMetricsResults (type #class) holding {metric selector -> value} for every metric above
- #isOwnMethod: aCompiledMethod - true if aCompiledMethod belongs to the class's own package and does not come from a trait; the criterion behind #numberOfMethods / #numberOfClassMethods, also used by MtMeteorScorer to pick its target methods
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
  metrics depthInProject.
  metrics numberOfClassMethods.
  metrics numberOfClassVariables.
  metrics numberOfClassInstanceVariables.
  metrics numberOfTraitMethods.
  metrics numberOfTraitClassMethods.
  metrics numberOfForeignExtensionMethods.
  metrics numberOfForeignExtensionClassMethods.
  metrics numberOfTraitVariables.
  metrics numberOfTraitClassInstanceVariables.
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
	^ self ownMethodsCountOf: self targetClass
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfVariables [
	^ self ownVariablesCountOf: self targetClass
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
	^ self ownMethodsCountOf: self targetClass class
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfClassVariables [
	^ self targetClass classVarNames size
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfClassInstanceVariables [
	^ self ownVariablesCountOf: self targetClass class
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfTraitMethods [
	^ self traitMethodsCountOf: self targetClass
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfTraitClassMethods [
	^ self traitMethodsCountOf: self targetClass class
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfForeignExtensionMethods [
	^ self foreignExtensionMethodsCountOf: self targetClass
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfForeignExtensionClassMethods [
	^ self foreignExtensionMethodsCountOf: self targetClass class
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfTraitVariables [
	^ self traitVariablesCountOf: self targetClass
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfTraitClassInstanceVariables [
	^ self traitVariablesCountOf: self targetClass class
]

{ #category : 'testing' }
MtClassMetrics >> isOwnMethod: aCompiledMethod [
	"A method of the class's own package that does not come from a trait; a method overriding a trait method counts. A class without a package is compared as is."

	^ aCompiledMethod isFromTrait not and: [
		  aCompiledMethod package == self targetClass package ]
]

{ #category : 'private' }
MtClassMetrics >> ownMethodsCountOf: aBehavior [
	^ aBehavior methods count: [ :each | self isOwnMethod: each ]
]

{ #category : 'private' }
MtClassMetrics >> traitMethodsCountOf: aBehavior [
	^ aBehavior methods count: [ :each | each isFromTrait ]
]

{ #category : 'private' }
MtClassMetrics >> foreignExtensionMethodsCountOf: aBehavior [
	"Methods from another package that do not come from a trait; a trait method from another package counts as a trait method."

	^ aBehavior methods count: [ :each |
		  each isFromTrait not and: [ (self isOwnMethod: each) not ] ]
]

{ #category : 'private' }
MtClassMetrics >> traitSlotNamesOf: aBehavior [
	"Answer the names of the slots the traits of aBehavior define. Take them from the traits themselves rather than from #traitComposition slots, which on the class side also lists the slots of Class (name, format, ...), so that the answer holds only trait slots."

	^ (aBehavior traitComposition allTraits
		   flatCollect: [ :each | each localSlots collect: [ :slot | slot name ] ]) asSet
]

{ #category : 'private' }
MtClassMetrics >> ownVariablesCountOf: aBehavior [
	| traitSlotNames |
	traitSlotNames := self traitSlotNamesOf: aBehavior.
	^ aBehavior instVarNames count: [ :each |
		  (traitSlotNames includes: each) not ]
]

{ #category : 'private' }
MtClassMetrics >> traitVariablesCountOf: aBehavior [
	| traitSlotNames |
	traitSlotNames := self traitSlotNamesOf: aBehavior.
	^ aBehavior instVarNames count: [ :each |
		  traitSlotNames includes: each ]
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
