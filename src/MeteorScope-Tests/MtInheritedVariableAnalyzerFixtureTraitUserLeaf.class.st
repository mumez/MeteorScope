"
I am a fixture class, a direct subclass of MtInheritedVariableAnalyzerFixtureTraitUser, whose methods access the trait-defined slots my superclass gets from MtInheritedVariableAnalyzerFixtureTrait. Used to verify that MtInheritedVariableAccessAnalyzer reports them as inherited from that superclass (depth 1).
"
Class {
	#name : 'MtInheritedVariableAnalyzerFixtureTraitUserLeaf',
	#superclass : 'MtInheritedVariableAnalyzerFixtureTraitUser',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureTraitUserLeaf class >> accessInheritedTraitClassVar [
	^ traitClassVar
]

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureTraitUserLeaf >> accessInheritedTraitVar [
	^ traitVar
]
