"
I am a fixture class, a direct subclass of MtInheritedVariableAnalyzerFixtureTraitUserLeaf, whose methods access the trait-defined slots my grandparent MtInheritedVariableAnalyzerFixtureTraitUser gets from MtInheritedVariableAnalyzerFixtureTrait. Used to verify that MtInheritedVariableAccessAnalyzer reports them as inherited from that grandparent (depth 2).
"
Class {
	#name : 'MtInheritedVariableAnalyzerFixtureTraitUserGrandLeaf',
	#superclass : 'MtInheritedVariableAnalyzerFixtureTraitUserLeaf',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureTraitUserGrandLeaf class >> accessGrandparentTraitClassVar [
	^ traitClassVar
]

{ #category : 'examples' }
MtInheritedVariableAnalyzerFixtureTraitUserGrandLeaf >> accessGrandparentTraitVar [
	^ traitVar
]
