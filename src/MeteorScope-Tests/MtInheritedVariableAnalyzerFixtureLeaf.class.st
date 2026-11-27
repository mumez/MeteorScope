"
I am a fixture class declaring instance variable 'ownVar', a direct subclass of MtInheritedVariableAnalyzerFixtureMiddle, with methods that access its own variable and variables inherited from its superclasses, used to verify MtInheritedVariableAnalyzer.
"
Class {
	#name : 'MtInheritedVariableAnalyzerFixtureLeaf',
	#superclass : 'MtInheritedVariableAnalyzerFixtureMiddle',
	#instVars : [
		'ownVar'
	],
	#classInstVars : [
		'ownClassVar'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureLeaf >> accessOwnVarOnly [
	ownVar := 1.
	^ ownVar
]

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureLeaf >> accessImmediateSuperVar [
	superVarB := 1.
	^ superVarB
]

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureLeaf >> accessBothInheritedVars [
	^ superVarA + superVarB + ownVar
]

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureLeaf >> accessRootSuperVarOnly [
	| temp |
	temp := superVarA.
	^ temp
]

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureLeaf class >> accessBothInheritedClassVars [
	^ classVarA + classVarB + ownClassVar
]
