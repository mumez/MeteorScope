"
I am a fixture trait declaring instance variable 'traitVar' and class instance variable 'traitClassVar', used to verify that MtInheritedVariableAccessAnalyzer measures trait-defined slots from the class that uses me rather than from me.
"
Trait {
	#name : 'MtInheritedVariableAnalyzerFixtureTrait',
	#instVars : [
		'traitVar'
	],
	#classInstVars : [
		'traitClassVar'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}
