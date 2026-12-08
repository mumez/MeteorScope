"
I am the exclusion policy of the meteor score: I decide which classes and methods are left out of scoring, and which classes are exempt from the rules that exempt shared pools. Exclusion is a scoring policy, not a metric, so it lives here rather than in MtClassMetrics or MtMethodMetrics.

Responsibility:
- Tell why a class is left out of scoring as a whole (#exclusionReasonsOfClass:): #trait for a trait, #ffiType for an FFI type class (a class inheriting from one of #ffiTypeRoots; the roots themselves are not FFI types)
- Tell whether a class is a SharedPool subclass (#isSharedPool:), whose class-side state is exempt while the class itself is still scored
- Tell why a method is left out of scoring (#exclusionReasonsOfMethod:): literal-only methods, methods without statements, primitive methods (even with fallback code) and FFI call methods
- Keep the FFI type roots, configurable so that tests and images without FFI work

Collaborators:
- MtMeteorClassScorer: asks me for the class and method exclusion reasons and the SharedPool test
- MtMeteorScorer: holds one of me and hands it to each MtMeteorClassScorer
- CompiledMethod: supplies the AST (#ast), #pragmas and the sent selectors (#messages) for the method rules
- ExternalStructure, FFIEnumeration: the default FFI type roots, looked up by name so that I also work in images without FFI
- SharedPool: the superclass of shared pools

Public API and Key Messages:
- #exclusionReasonsOfClass: aClass - #(#trait), #(#ffiType) or #() (a metaclass is replaced by its instance side; a shared pool is only partially exempt, so it is not listed)
- #exclusionReasonsOfMethod: aCompiledMethod - the matching rules as symbols, in the order #literalOnly, #noStatements, #primitive, #ffiCall (empty when none applies)
- #isSharedPool: aClass - true if aClass inherits from SharedPool
- #isFFIType: aClass - true if aClass inherits from any of #ffiTypeRoots
- #isLiteralOnly:, #hasNoStatements:, #isPrimitive:, #isFFICall: - the single method rules
- #ffiTypeRoots / #ffiTypeRoots: - the classes whose subclasses count as FFI types; defaults to ExternalStructure and FFIEnumeration when they exist

Example:
  exclusion := MtMeteorScoreExclusion new.
  exclusion exclusionReasonsOfClass: OrderedCollection. ""#()""
  exclusion exclusionReasonsOfMethod: Object >> #yourself. ""#()""
  exclusion isSharedPool: ChronologyConstants.

Internal Representation:
- ffiTypeRoots - the FFI type root classes; nil until first used, then the defaults unless set with #ffiTypeRoots:
"
Class {
	#name : 'MtMeteorScoreExclusion',
	#superclass : 'Object',
	#instVars : [
		'ffiTypeRoots'
	],
	#category : 'MeteorScope-Scorer',
	#package : 'MeteorScope-Scorer'
}

{ #category : 'private' }
MtMeteorScoreExclusion >> defaultFFITypeRoots [
	^ self ffiTypeRootNames
		  select: [ :each | Smalltalk globals includesKey: each ]
		  thenCollect: [ :each | Smalltalk globals at: each ]
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> exclusionReasonsOfClass: aClass [
	| class |
	class := aClass instanceSide.
	class isTrait ifTrue: [ ^ #( #trait ) ].
	(self isFFIType: class) ifTrue: [ ^ #( #ffiType ) ].
	^ #(  )
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> exclusionReasonsOfMethod: aCompiledMethod [
	^ self methodExclusionRules
		  select: [ :each | self perform: each value with: aCompiledMethod ]
		  thenCollect: [ :each | each key ]
]

{ #category : 'constants' }
MtMeteorScoreExclusion >> ffiTypeRootNames [
	^ #( #ExternalStructure #FFIEnumeration )
]

{ #category : 'accessing' }
MtMeteorScoreExclusion >> ffiTypeRoots [
	^ ffiTypeRoots ifNil: [ ffiTypeRoots := self defaultFFITypeRoots ]
]

{ #category : 'accessing' }
MtMeteorScoreExclusion >> ffiTypeRoots: aCollectionOfClasses [
	ffiTypeRoots := aCollectionOfClasses
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> hasNoStatements: aCompiledMethod [
	^ aCompiledMethod ast body statements isEmpty
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isFFICall: aCompiledMethod [
	^ aCompiledMethod messages anySatisfy: [ :each |
		  each beginsWith: 'ffiCall' ]
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isFFIType: aClass [
	^ self ffiTypeRoots anySatisfy: [ :each |
		  aClass instanceSide inheritsFrom: each ]
]

{ #category : 'private' }
MtMeteorScoreExclusion >> isLiteralExpression: aNode [
	aNode isLiteralNode ifTrue: [ ^ true ].
	^ aNode isDynamicArray and: [
		  aNode statements allSatisfy: [ :each |
			  self isLiteralExpression: each ] ]
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isLiteralOnly: aCompiledMethod [
	| statements |
	statements := aCompiledMethod ast body statements.
	^ statements notEmpty and: [
		  statements allSatisfy: [ :each |
			  self isLiteralExpression: (each isReturn
					   ifTrue: [ each value ]
					   ifFalse: [ each ]) ] ]
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isPrimitive: aCompiledMethod [
	^ aCompiledMethod pragmas anySatisfy: [ :each |
		  each selector beginsWith: 'primitive:' ]
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isSharedPool: aClass [
	^ aClass instanceSide inheritsFrom: SharedPool
]

{ #category : 'constants' }
MtMeteorScoreExclusion >> methodExclusionRules [
	^ {
		  (#literalOnly -> #isLiteralOnly:).
		  (#noStatements -> #hasNoStatements:).
		  (#primitive -> #isPrimitive:).
		  (#ffiCall -> #isFFICall:) }
]
