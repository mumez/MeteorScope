"
I am the exclusion policy of the meteor score: I decide which classes and methods are left out of scoring, and which classes are exempt from the rules that exempt shared pools. Exclusion is a scoring policy, not a metric, so it lives here rather than in MtClassMetrics or MtMethodMetrics.

Responsibility:
- Tell why a class is left out of scoring as a whole (#exclusionReasonsOfClass:): #trait for a trait, #ffiType for an FFI type class (a class inheriting from one of #ffiTypeRoots; the roots themselves are not FFI types)
- Tell why a class collected within a package is left out as a whole (#exclusionReasonsOfClass:in:): the reasons above, followed by #testRelated when I exclude test-related classes (#shouldExcludeTestRelatedClasses, true by default) and the class is test related within the package (#isTestRelated:in:), then #extension when I exclude extensions (#shouldExcludeExtensions, false by default) and the package only extends the class (#isExtension:in:). By default the extension part is scored with the method rules, and my method rules apply to extension methods too
- Tell whether a class is test related within a package (#isTestRelated:in:): a subclass of TestCase, TestSuite or TestResource (the roots themselves are not), a class whose own package name matches one of #testPackageNamePatterns, or a class collected within a package whose name matches them (so a test package's extensions are test related too). Names are matched case-sensitively and package tags are not looked at; a non-test class in a package named like a test package is a tolerated false positive
- Tell whether a class is a SharedPool subclass (#isSharedPool:), whose class-side state is exempt while the class itself is still scored
- Tell why a method is left out of scoring (#exclusionReasonsOfMethod:): literal-only methods, methods without statements, primitive methods (even with fallback code) and FFI call methods
- Keep the FFI type roots, configurable so that tests and images without FFI work

Collaborators:
- MtMeteorClassScorer: asks me whether a class (within its package) or a method is excluded, for the class exclusion reasons, the extension test and the SharedPool test
- Package: the package a class is scored within, compared with the class's own package and asked whether it extends the class (#extendsClass:)
- MtMeteorScorer: holds one of me and hands it to each MtMeteorClassScorer
- CompiledMethod: supplies the AST (#ast), #pragmas and the sent selectors (#messages) for the method rules
- ExternalStructure, FFIEnumeration: the default FFI type roots, looked up by name so that I also work in images without FFI
- TestCase, TestSuite, TestResource: the SUnit roots of test classes (#testRootNames), looked up by name so that I also work in images without SUnit
- SharedPool: the superclass of shared pools

Public API and Key Messages:
- #exclusionReasonsOfClass: aClass - #(#trait), #(#ffiType) or #() (a metaclass is replaced by its instance side; a shared pool is only partially exempt, so it is not listed)
- #exclusionReasonsOfClass: aClass in: aPackage - the same, followed by #testRelated when #shouldExcludeTestRelatedClasses is true and aClass is test related within aPackage, then #extension when #shouldExcludeExtensions is true and aPackage only extends aClass
- #isExcludedClass: aClass in: aPackage - true if #exclusionReasonsOfClass:in: answers any reason
- #isExtension: aClass in: aPackage - true if aPackage only extends aClass: aPackage adds methods to aClass, which another package defines (a metaclass is replaced by its instance side); false for a package unrelated to aClass
- #shouldExcludeExtensions / #shouldExcludeExtensions: aBoolean - whether extension parts are excluded as a whole (default false)
- #shouldExcludeTestRelatedClasses / #shouldExcludeTestRelatedClasses: aBoolean - whether test-related classes are excluded as a whole (default true)
- #isTestRelated: aClass in: aPackage - true if aClass (a metaclass is replaced by its instance side) is a test class (#isTestClass:), its package name is a test package name, or aPackage's name is a test package name (#isTestPackageName:); independent of #shouldExcludeTestRelatedClasses
- #isTestClass: aClass - true if aClass inherits from TestCase, TestSuite or TestResource
- #isTestPackageName: aString - true if aString matches any of #testPackageNamePatterns case-sensitively
- #testRootNames - #(#TestCase #TestSuite #TestResource); #testPackageNamePatterns - #('*-Tests*' '*-Test' '*Test-*' '*Tests')
- #exclusionReasonsOfMethod: aCompiledMethod - the matching rules as symbols, in the order #literalOnly, #noStatements, #primitive, #ffiCall (empty when none applies)
- #isExcludedMethod: aCompiledMethod - true if #exclusionReasonsOfMethod: answers any reason
- #isSharedPool: aClass - true if aClass inherits from SharedPool
- #isFFIType: aClass - true if aClass inherits from any of #ffiTypeRoots
- #isLiteralOnly:, #hasNoStatements:, #isPrimitive:, #isFFICall: - the single method rules
- #ffiTypeRoots / #ffiTypeRoots: - the classes whose subclasses count as FFI types; defaults to ExternalStructure and FFIEnumeration when they exist

Example:
  exclusion := MtMeteorScoreExclusion new.
  exclusion exclusionReasonsOfClass: OrderedCollection. ""#()""
  exclusion exclusionReasonsOfClass: ClassTestCase in: ClassTestCase package. ""#(#testRelated)""
  exclusion shouldExcludeExtensions: true.
  exclusion exclusionReasonsOfClass: OrderedCollection in: aNonTestPackageExtendingIt. ""#(#extension)""
  exclusion exclusionReasonsOfClass: OrderedCollection in: aTestPackageExtendingIt. ""#(#testRelated #extension)""
  exclusion shouldExcludeTestRelatedClasses: false.
  exclusion exclusionReasonsOfClass: ClassTestCase in: ClassTestCase package. ""#()""
  exclusion exclusionReasonsOfMethod: Object >> #yourself. ""#()""
  exclusion isSharedPool: ChronologyConstants.

Internal Representation:
- ffiTypeRoots - the FFI type root classes; nil until first used, then the defaults unless set with #ffiTypeRoots:
- shouldExcludeExtensions - a Boolean, false unless set with #shouldExcludeExtensions:
- shouldExcludeTestRelatedClasses - a Boolean, true unless set with #shouldExcludeTestRelatedClasses:
"
Class {
	#name : 'MtMeteorScoreExclusion',
	#superclass : 'Object',
	#instVars : [
		'ffiTypeRoots',
		'shouldExcludeExtensions',
		'shouldExcludeTestRelatedClasses'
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
MtMeteorScoreExclusion >> exclusionReasonsOfClass: aClass in: aPackage [
	"Answer why aClass, as collected within aPackage, is left out of scoring as a whole: the reasons of #exclusionReasonsOfClass:, followed by #testRelated when I exclude test-related classes and aClass is test related within aPackage, then #extension when I exclude extensions and aPackage only extends aClass."

	| reasons |
	reasons := self exclusionReasonsOfClass: aClass.
	(self shouldExcludeTestRelatedClasses and: [ self isTestRelated: aClass in: aPackage ]) ifTrue: [
		reasons := reasons , #( #testRelated ) ].
	(self shouldExcludeExtensions and: [ self isExtension: aClass in: aPackage ]) ifTrue: [
		reasons := reasons , #( #extension ) ].
	^ reasons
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

{ #category : 'initialization' }
MtMeteorScoreExclusion >> initialize [
	super initialize.
	shouldExcludeExtensions := false.
	shouldExcludeTestRelatedClasses := true
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isExcludedClass: aClass in: aPackage [
	"True if aClass, as collected within aPackage, is left out of scoring as a whole."

	^ (self exclusionReasonsOfClass: aClass in: aPackage) notEmpty
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isExcludedMethod: aCompiledMethod [
	"True if aCompiledMethod is left out of scoring."

	^ (self exclusionReasonsOfMethod: aCompiledMethod) notEmpty
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isExtension: aClass in: aPackage [
	"True if aPackage only extends aClass (a metaclass is replaced by its instance side), which another package defines. A package that neither defines nor extends aClass does not extend it."

	| class |
	class := aClass instanceSide.
	^ class package ~= aPackage and: [ aPackage extendsClass: class ]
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

{ #category : 'private' }
MtMeteorScoreExclusion >> pattern: aPattern matches: aString [
	"True if aString matches aPattern, in which * stands for any (possibly empty) run of characters, case-sensitively (String>>#match: ignores case)."

	| parts index |
	parts := aPattern splitOn: $*.
	parts size = 1 ifTrue: [ ^ aPattern = aString ].
	(aString beginsWith: parts first) ifFalse: [ ^ false ].
	(aString endsWith: parts last) ifFalse: [ ^ false ].
	aString size < (parts first size + parts last size) ifTrue: [ ^ false ].
	index := parts first size + 1.
	parts allButFirst allButLast do: [ :each |
		each ifNotEmpty: [
			index := aString findString: each startingAt: index caseSensitive: true.
			index = 0 ifTrue: [ ^ false ].
			index := index + each size ] ].
	^ index - 1 <= (aString size - parts last size)
]

{ #category : 'accessing' }
MtMeteorScoreExclusion >> shouldExcludeExtensions [
	"True if the extension part of a class, scored within a package that only extends it, is left out as a whole."

	^ shouldExcludeExtensions
]

{ #category : 'accessing' }
MtMeteorScoreExclusion >> shouldExcludeExtensions: aBoolean [
	shouldExcludeExtensions := aBoolean
]

{ #category : 'accessing' }
MtMeteorScoreExclusion >> shouldExcludeTestRelatedClasses [
	"True if test-related classes (#isTestRelated:in:) are left out as a whole."

	^ shouldExcludeTestRelatedClasses
]

{ #category : 'accessing' }
MtMeteorScoreExclusion >> shouldExcludeTestRelatedClasses: aBoolean [
	shouldExcludeTestRelatedClasses := aBoolean
]

{ #category : 'constants' }
MtMeteorScoreExclusion >> testPackageNamePatterns [
	"Case-sensitive package name patterns of test packages (* matches any run of characters)."

	^ #( '*-Tests*' '*-Test' '*Test-*' '*Tests' )
]

{ #category : 'constants' }
MtMeteorScoreExclusion >> testRootNames [
	^ #( #TestCase #TestSuite #TestResource )
]

{ #category : 'private' }
MtMeteorScoreExclusion >> testRoots [
	"The SUnit root classes, looked up by name so that I also work in images without SUnit."

	^ self testRootNames
		  select: [ :each | Smalltalk globals includesKey: each ]
		  thenCollect: [ :each | Smalltalk globals at: each ]
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isTestClass: aClass [
	"True if aClass (a metaclass is replaced by its instance side) inherits from TestCase, TestSuite or TestResource; the roots themselves are not test classes."

	| class |
	class := aClass instanceSide.
	^ self testRoots anySatisfy: [ :each | class inheritsFrom: each ]
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isTestPackageName: aString [
	"True if aString matches any of #testPackageNamePatterns, case-sensitively."

	^ self testPackageNamePatterns anySatisfy: [ :each |
		  self pattern: each matches: aString ]
]

{ #category : 'testing' }
MtMeteorScoreExclusion >> isTestRelated: aClass in: aPackage [
	"True if aClass (a metaclass is replaced by its instance side), as collected within aPackage, is test related: a TestCase, TestSuite or TestResource subclass, a class of a test package, or a class collected within a test package (e.g. a test package's extension). Package tags are not looked at."

	| class |
	class := aClass instanceSide.
	^ (self isTestClass: class) or: [
		  (self isTestPackageName: class package name) or: [
			  self isTestPackageName: aPackage name ] ]
]
