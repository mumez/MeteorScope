"
I am a fixture class whose methods each hit (or deliberately miss) one of the method-level score exclusion rules, used to verify MtMethodMetrics' exclusion testing messages (#isLiteralOnly, #hasNoStatements, #isPrimitive, #isFFICall, #exclusionReasons, #isExcludedFromScore) on both the instance side and the class side.

The primitive and FFI methods are never executed: they name a nonexistent plugin and C function, and only their source shape matters.
"
Class {
	#name : 'MtScoreExclusionFixture',
	#superclass : 'Object',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtScoreExclusionFixture class >> classCallsFFI [
	^ self ffiCall: #(int mtNoSuchClassFunction (void))
]

{ #category : 'examples' }
MtScoreExclusionFixture class >> classCommentOnly [
	"Only a comment, no statements"
]

{ #category : 'examples' }
MtScoreExclusionFixture class >> classLiteralString [
	^ 'literal'
]

{ #category : 'examples' }
MtScoreExclusionFixture class >> classNotExcluded [
	^ self new
]

{ #category : 'examples' }
MtScoreExclusionFixture class >> classPrimitiveWithFallback [
	<primitive: 'primitiveMtNoSuchClassPrimitive' module: 'MtNoSuchPlugin'>
	^ self primitiveFailed
]

{ #category : 'examples' }
MtScoreExclusionFixture >> braceArrayWithNonLiteral [
	^ { 1. self }
]

{ #category : 'examples' }
MtScoreExclusionFixture >> callsFFI [
	^ self ffiCall: #(int mtNoSuchFunction (int 1))
]

{ #category : 'examples' }
MtScoreExclusionFixture >> callsFFIWithLibrary [
	^ self ffiCall: #(int mtNoSuchFunction (void)) library: 'mtNoSuchLibrary'
]

{ #category : 'examples' }
MtScoreExclusionFixture >> callsNonFFISelectorStartingWithFfi [
	^ self ffiLibrary
]

{ #category : 'examples' }
MtScoreExclusionFixture >> commentOnly [
	"Only a comment, no statements"
]

{ #category : 'examples' }
MtScoreExclusionFixture >> empty [
]

{ #category : 'examples' }
MtScoreExclusionFixture >> ffiLibrary [
	^ nil
]

{ #category : 'examples' }
MtScoreExclusionFixture >> literalArray [
	^ #(1 2 #three 'four' #(5 6))
]

{ #category : 'examples' }
MtScoreExclusionFixture >> literalNestedBraceArray [
	^ { 1. 'two'. #(3). { #four. { 5.0 } } }
]

{ #category : 'examples' }
MtScoreExclusionFixture >> literalNumber [
	^ 42
]

{ #category : 'examples' }
MtScoreExclusionFixture >> literalStatements [
	'first'.
	^ 2
]

{ #category : 'examples' }
MtScoreExclusionFixture >> nonPrimitivePragma [
	<mtScoreExclusionFixturePragma>
	^ self
]

{ #category : 'examples' }
MtScoreExclusionFixture >> notExcluded [
	^ self literalNumber + 1
]

{ #category : 'examples' }
MtScoreExclusionFixture >> primitiveWithFallback [
	<primitive: 'primitiveMtNoSuchPrimitive' module: 'MtNoSuchPlugin'>
	^ self primitiveFailed
]

{ #category : 'examples' }
MtScoreExclusionFixture >> primitiveWithoutFallback [
	<primitive: 'primitiveMtNoSuchPrimitive' module: 'MtNoSuchPlugin'>
]

{ #category : 'examples' }
MtScoreExclusionFixture >> returnsSelf [
	^ self
]
