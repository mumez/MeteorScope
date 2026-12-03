"
I compute metrics for a single compiled method. Simple metrics are computed directly; structurally more involved metrics are delegated to dedicated analyzer classes.

Responsibility:
- Report the approximate lines of code of a method (#linesOfCode)
- Report the number of arguments a method declares (#numberOfArguments)
- Report the number of temporary variables a method declares, excluding arguments (#numberOfTemporaryVariables)
- Report the maximum block-nesting depth of a method (#nestingDepth), delegating to MtNestingDepthAnalyzer
- Report how many ifTrue:ifFalse: / ifFalse:ifTrue: sends a method makes (#numberOfIfTrueIfFalse), delegating to MtIfTrueIfFalseAnalyzer
- Report which inherited instance variables a method directly accesses, and from how many levels up (#inheritedVariables), delegating to MtInheritedVariableAccessAnalyzer
- Collect all of the above into an MtMetricsResults of type #method (#collectAll, inherited from MtMetrics)
- Tell whether a method is excluded from scoring, and by which rules (#isExcludedFromScore, #exclusionReasons): literal-only methods, methods without statements, primitive methods (even with fallback code) and FFI call methods. These are 'testing' messages, not metrics, so #collectAll leaves them out

Collaborators:
- CompiledMethod: the subject being measured, supplying #numArgs, the AST via #ast, #pragmas and the sent selectors via #messages
- RBMethodNode: supplies #temporaries (declared temporary variables, excluding arguments)
- MtNestingDepthAnalyzer, MtIfTrueIfFalseAnalyzer, MtInheritedVariableAccessAnalyzer: perform the AST-walking metrics on our behalf
- MtMetricsResults: created with our #resultsType (#method) and #subject

Public API and Key Messages:
- MtMethodMetrics class >> on: aCompiledMethod - creates a metrics instance for aCompiledMethod
- #linesOfCode - approximate lines of code, including comments, excluding blank lines
- #numberOfArguments - number of arguments
- #numberOfTemporaryVariables - number of declared temporary variables (| ... |), not counting arguments
- #nestingDepth - maximum block-nesting depth
- #numberOfIfTrueIfFalse - number of ifTrue:ifFalse: / ifFalse:ifTrue: sends, including nested ones
- #inheritedVariables - a Dictionary mapping each inherited instance variable's name to its inheritance depth
- #subject - the measured CompiledMethod (a class-side method stays as given)
- #collectAll - an MtMetricsResults (type #method) holding {metric selector -> value} for every metric above
- #isLiteralOnly - true if every statement (ignoring ^) is a literal, a literal array, or a brace array of such literals (nesting allowed)
- #hasNoStatements - true for empty or comment-only methods
- #isPrimitive - true if the method has a pragma whose selector begins with primitive:
- #isFFICall - true if the method sends a selector beginning with ffiCall
- #exclusionReasons - the matching rules as symbols, in the order #literalOnly, #noStatements, #primitive, #ffiCall (empty when none applies)
- #isExcludedFromScore - true if any exclusion rule applies

Example:
  metrics := MtMethodMetrics on: (ClassA >> #methodA).
  metrics linesOfCode.
  metrics numberOfArguments.
  metrics numberOfTemporaryVariables.
  metrics nestingDepth.
  metrics numberOfIfTrueIfFalse.
  metrics inheritedVariables.
  metrics collectAll.
  metrics isExcludedFromScore.
  metrics exclusionReasons.

A class-side method also works (for example, ClassA class >> #methodA).

Internal Representation:
- targetMethod - the CompiledMethod being measured
"
Class {
	#name : 'MtMethodMetrics',
	#superclass : 'MtMetrics',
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

{ #category : 'metrics' }
MtMethodMetrics >> linesOfCode [
	^ self targetMethod linesOfCode
]

{ #category : 'metrics' }
MtMethodMetrics >> numberOfArguments [
	^ self targetMethod numArgs
]

{ #category : 'metrics' }
MtMethodMetrics >> numberOfTemporaryVariables [
	^ self targetMethod ast temporaries size
]

{ #category : 'metrics' }
MtMethodMetrics >> nestingDepth [
	^ MtNestingDepthAnalyzer depthOf: self targetMethod
]

{ #category : 'metrics' }
MtMethodMetrics >> numberOfIfTrueIfFalse [
	^ MtIfTrueIfFalseAnalyzer countOf: self targetMethod
]

{ #category : 'metrics' }
MtMethodMetrics >> inheritedVariables [
	^ MtInheritedVariableAccessAnalyzer inheritedVariablesOf: self targetMethod
]

{ #category : 'testing' }
MtMethodMetrics >> isLiteralOnly [
	| statements |
	statements := self targetMethod ast body statements.
	^ statements notEmpty and: [
		  statements allSatisfy: [ :each |
			  self isLiteralExpression: (each isReturn
					   ifTrue: [ each value ]
					   ifFalse: [ each ]) ] ]
]

{ #category : 'testing' }
MtMethodMetrics >> hasNoStatements [
	^ self targetMethod ast body statements isEmpty
]

{ #category : 'testing' }
MtMethodMetrics >> isPrimitive [
	^ self targetMethod pragmas anySatisfy: [ :each |
		  each selector beginsWith: 'primitive:' ]
]

{ #category : 'testing' }
MtMethodMetrics >> isFFICall [
	^ self targetMethod messages anySatisfy: [ :each |
		  each beginsWith: 'ffiCall' ]
]

{ #category : 'testing' }
MtMethodMetrics >> exclusionReasons [
	^ self exclusionRules
		  select: [ :each | self perform: each value ]
		  thenCollect: [ :each | each key ]
]

{ #category : 'testing' }
MtMethodMetrics >> isExcludedFromScore [
	^ self exclusionReasons notEmpty
]

{ #category : 'constants' }
MtMethodMetrics >> exclusionRules [
	^ {
		  (#literalOnly -> #isLiteralOnly).
		  (#noStatements -> #hasNoStatements).
		  (#primitive -> #isPrimitive).
		  (#ffiCall -> #isFFICall) }
]

{ #category : 'private' }
MtMethodMetrics >> isLiteralExpression: aNode [
	aNode isLiteralNode ifTrue: [ ^ true ].
	^ aNode isDynamicArray and: [
		  aNode statements allSatisfy: [ :each |
			  self isLiteralExpression: each ] ]
]

{ #category : 'accessing' }
MtMethodMetrics >> targetMethod [
	^ targetMethod
]

{ #category : 'accessing' }
MtMethodMetrics >> subject [
	^ self targetMethod
]

{ #category : 'accessing' }
MtMethodMetrics >> targetMethod: aCompiledMethod [
	targetMethod := aCompiledMethod
]

{ #category : 'constants' }
MtMethodMetrics >> resultsType [
	^ #method
]
