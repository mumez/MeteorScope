"
I am a fixture class using MtInheritedVariableAnalyzerFixtureTrait, so the trait's 'traitVar' and 'traitClassVar' are my own state. My methods access them to verify that MtInheritedVariableAccessAnalyzer does not report a class's own trait-defined slots as inherited.
"
Class {
	#name : 'MtInheritedVariableAnalyzerFixtureTraitUser',
	#superclass : 'Object',
	#traits : 'MtInheritedVariableAnalyzerFixtureTrait',
	#classTraits : 'MtInheritedVariableAnalyzerFixtureTrait classTrait',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureTraitUser class >> accessOwnTraitClassVar [
	^ traitClassVar
]

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureTraitUser >> accessOwnTraitVar [
	^ traitVar
]
