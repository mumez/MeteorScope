"
I compute metrics for a single compiled method. Simple metrics are computed directly; structurally more involved metrics are delegated to dedicated analyzer classes.

Responsibility:
- Report the approximate lines of code of a method (#linesOfCode)
- Report the number of arguments a method declares (#numberOfArguments)
- Report the number of temporary variables a method declares, excluding arguments (#numberOfTemporaryVariables)
- Report the maximum block-nesting depth of a method (#nestingDepth), delegating to MtNestingDepthAnalyzer
- Report how many ifTrue:ifFalse: / ifFalse:ifTrue: sends a method makes (#numberOfIfTrueIfFalse), delegating to MtIfTrueIfFalseAnalyzer
- Report which inherited instance variables a method directly accesses, and from how many levels up (#inheritedVariables), delegating to MtInheritedVariableAccessAnalyzer

Collaborators:
- CompiledMethod: the subject being measured, supplying #numArgs and the AST via #ast
- RBMethodNode: supplies #temporaries (declared temporary variables, excluding arguments)
- MtNestingDepthAnalyzer, MtIfTrueIfFalseAnalyzer, MtInheritedVariableAccessAnalyzer: perform the AST-walking metrics on our behalf

Public API and Key Messages:
- MtMethodMetrics class >> on: aCompiledMethod - creates a metrics instance for aCompiledMethod
- #linesOfCode - approximate lines of code, including comments, excluding blank lines
- #numberOfArguments - number of arguments
- #numberOfTemporaryVariables - number of declared temporary variables (| ... |), not counting arguments
- #nestingDepth - maximum block-nesting depth
- #numberOfIfTrueIfFalse - number of ifTrue:ifFalse: / ifFalse:ifTrue: sends, including nested ones
- #inheritedVariables - a Dictionary mapping each inherited instance variable's name to its inheritance depth

Example:
  metrics := MtMethodMetrics on: (ClassA >> #methodA).
  metrics linesOfCode.
  metrics numberOfArguments.
  metrics numberOfTemporaryVariables.
  metrics nestingDepth.
  metrics numberOfIfTrueIfFalse.
  metrics inheritedVariables.

A class-side method also works (for example, ClassA class >> #methodA).

Internal Representation:
- targetMethod - the CompiledMethod being measured
"
Class {
	#name : 'MtMethodMetrics',
	#superclass : 'Object',
	#instVars : [
		'targetMethod'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtMethodMetrics class >> on: aCompiledMethod [
	^ self new
		targetMethod: aCompiledMethod;
		yourself
]

{ #category : 'actions' }
MtMethodMetrics >> linesOfCode [
	^ self targetMethod linesOfCode
]

{ #category : 'actions' }
MtMethodMetrics >> numberOfArguments [
	^ self targetMethod numArgs
]

{ #category : 'actions' }
MtMethodMetrics >> numberOfTemporaryVariables [
	^ self targetMethod ast temporaries size
]

{ #category : 'actions' }
MtMethodMetrics >> nestingDepth [
	^ MtNestingDepthAnalyzer depthOf: self targetMethod
]

{ #category : 'actions' }
MtMethodMetrics >> numberOfIfTrueIfFalse [
	^ MtIfTrueIfFalseAnalyzer countOf: self targetMethod
]

{ #category : 'actions' }
MtMethodMetrics >> inheritedVariables [
	^ MtInheritedVariableAccessAnalyzer inheritedVariablesOf: self targetMethod
]

{ #category : 'accessing' }
MtMethodMetrics >> targetMethod [
	^ targetMethod
]

{ #category : 'accessing' }
MtMethodMetrics >> targetMethod: aCompiledMethod [
	targetMethod := aCompiledMethod
]
