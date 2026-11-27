"
I count how many ifTrue:ifFalse: or ifFalse:ifTrue: message sends occur in a compiled method's AST.

Responsibility:
- Report how many times a method sends #ifTrue:ifFalse: or #ifFalse:ifTrue:, anywhere in its body, including inside nested blocks
- One-way conditionals (plain #ifTrue: or #ifFalse: alone) are not counted

Collaborators:
- CompiledMethod: supplies the AST via #ast
- RBMessageNode / RBProgramNode: the AST node types walked during analysis

Public API and Key Messages:
- MtIfTrueIfFalseAnalyzer class >> countOf: aCompiledMethod - convenience to measure one method
- #countOf: aCompiledMethod - returns the number of ifTrue:ifFalse: / ifFalse:ifTrue: sends as an Integer

Example:
  MtIfTrueIfFalseAnalyzer countOf: (ClassA >> #methodA).
  ""A method with no two-way conditional sends returns 0.""

Internal Representation:
- (stateless; all computation happens through the CompiledMethod passed as a method argument)
"
Class {
	#name : 'MtIfTrueIfFalseAnalyzer',
	#superclass : 'Object',
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtIfTrueIfFalseAnalyzer class >> countOf: aCompiledMethod [
	^ self new countOf: aCompiledMethod
]

{ #category : 'accessing' }
MtIfTrueIfFalseAnalyzer >> countOf: aCompiledMethod [
	^ (aCompiledMethod ast allChildren
		select: [ :each | self isIfTrueIfFalseMessage: each ])
		size
]

{ #category : 'private' }
MtIfTrueIfFalseAnalyzer >> isIfTrueIfFalseMessage: aNode [
	^ aNode isMessage
		and: [ #(#ifTrue:ifFalse: #ifFalse:ifTrue:) includes: aNode selector ]
]
