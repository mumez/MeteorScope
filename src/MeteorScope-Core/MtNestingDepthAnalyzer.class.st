"
I compute the maximum block-nesting depth of a compiled method by walking its abstract syntax tree.

Responsibility:
- Parse a CompiledMethod's AST and measure how deeply blocks (the arguments of ifTrue:, whileTrue:, do:, and similar control-flow messages) are nested inside one another

Collaborators:
- CompiledMethod: supplies the AST via #ast
- RBBlockNode / RBProgramNode: the AST node types walked during analysis

Public API and Key Messages:
- MtNestingDepthAnalyzer class >> depthOf: aCompiledMethod - convenience to measure one method
- #depthOf: aCompiledMethod - returns the maximum nesting depth as an Integer

Example:
  MtNestingDepthAnalyzer depthOf: (ClassA >> #methodA).
  ""A method with no blocks returns 0; each level of nested blocks adds 1.""

Internal Representation:
- (stateless; all computation happens through the AST passed as a method argument)
"
Class {
	#name : 'MtNestingDepthAnalyzer',
	#superclass : 'Object',
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtNestingDepthAnalyzer class >> depthOf: aCompiledMethod [
	^ self new depthOf: aCompiledMethod
]

{ #category : 'accessing' }
MtNestingDepthAnalyzer >> depthOf: aCompiledMethod [
	^ self maxDepthOf: aCompiledMethod ast currentDepth: 0
]

{ #category : 'private' }
MtNestingDepthAnalyzer >> maxDepthOf: aNode currentDepth: anInteger [
	| childDepth maxDepth |
	childDepth := aNode isBlock
		ifTrue: [ anInteger + 1 ]
		ifFalse: [ anInteger ].
	maxDepth := childDepth.
	aNode children do: [ :each |
		maxDepth := maxDepth max: (self maxDepthOf: each currentDepth: childDepth) ].
	^ maxDepth
]
