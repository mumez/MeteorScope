"
I detect direct accesses, within a compiled method, to instance variables that are declared on one of the method's superclasses rather than on the method's own class.

Responsibility:
- For a given CompiledMethod, find every instance variable it directly reads or writes that is declared on an ancestor class
- Report, for each such variable name, how many steps up the inheritance chain its declaring class sits relative to the method's own class (1 for the immediate superclass, 2 for the grandparent, and so on)
- Variables declared directly on the method's own class are not inherited and are excluded from the result

Collaborators:
- CompiledMethod: supplies the AST via #ast and its defining class via #methodClass
- OCVariableNode: the AST node type inspected for instance variable bindings
- InstanceVariableSlot: the binding carried by a variable node, whose #definingClass identifies the declaring class
- Behavior: supplies #withAllSuperclasses to compute inheritance distance

Public API and Key Messages:
- MtInheritedVariableAccessAnalyzer class >> inheritedVariablesOf: aCompiledMethod - convenience to measure one method
- #inheritedVariablesOf: aCompiledMethod - returns a Dictionary mapping each inherited variable's name (Symbol) to its inheritance depth (Integer)

Example:
  MtInheritedVariableAccessAnalyzer inheritedVariablesOf: (ClassA >> #methodA).
  ""{#superVarA -> 1. #superVarB -> 2} asDictionary""

A class-side method also works, reporting inherited class instance variables, since methodClass is then the metaclass and both #definingClass and #withAllSuperclasses operate on it the same way:

  MtInheritedVariableAccessAnalyzer inheritedVariablesOf: (ClassA class >> #methodA).

Internal Representation:
- (stateless; all computation happens through the CompiledMethod passed as a method argument)
"
Class {
	#name : 'MtInheritedVariableAccessAnalyzer',
	#superclass : 'Object',
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtInheritedVariableAccessAnalyzer class >> inheritedVariablesOf: aCompiledMethod [
	^ self new inheritedVariablesOf: aCompiledMethod
]

{ #category : 'accessing' }
MtInheritedVariableAccessAnalyzer >> inheritedVariablesOf: aCompiledMethod [
	| methodClass result |
	methodClass := aCompiledMethod methodClass.
	result := Dictionary new.
	aCompiledMethod ast allChildren do: [ :each |
		(self isInheritedInstanceVariableAccess: each ofClass: methodClass)
			ifTrue: [
				result
					at: each name
					put: (self inheritDepthOf: each binding definingClass from: methodClass) ] ].
	^ result
]

{ #category : 'private' }
MtInheritedVariableAccessAnalyzer >> isInheritedInstanceVariableAccess: aNode ofClass: methodClass [
	^ aNode isVariable
		and: [ aNode binding isInstanceVariable
			and: [ aNode binding definingClass ~= methodClass ] ]
]

{ #category : 'private' }
MtInheritedVariableAccessAnalyzer >> inheritDepthOf: definingClass from: methodClass [
	^ (methodClass withAllSuperclasses indexOf: definingClass) - 1
]
