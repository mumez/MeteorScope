Class {
	#name : 'MtInheritedVariableAccessAnalyzerTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testOwnVariableOnlyIsExcluded [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureLeaf >> #accessOwnVarOnly).
	self assert: result isEmpty
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testImmediateSuperclassVariable [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureLeaf >> #accessImmediateSuperVar).
	self assert: result equals: (Dictionary newFrom: { #superVarB -> 1 })
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testRootSuperclassVariable [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureLeaf >> #accessRootSuperVarOnly).
	self assert: result equals: (Dictionary newFrom: { #superVarA -> 2 })
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testBothInheritedVariablesExcludingOwnVariable [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureLeaf >> #accessBothInheritedVars).
	self assert: result equals: (Dictionary newFrom: { #superVarA -> 2. #superVarB -> 1 })
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testClassSideInheritedClassInstanceVariables [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureLeaf class >> #accessBothInheritedClassVars).
	self assert: result equals: (Dictionary newFrom: { #classVarA -> 2. #classVarB -> 1 })
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testOwnTraitVariableIsExcluded [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureTraitUser >> #accessOwnTraitVar).
	self assert: result isEmpty
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testTraitVariableInheritedFromSuperclass [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureTraitUserLeaf >> #accessInheritedTraitVar).
	self assert: result equals: (Dictionary newFrom: { #traitVar -> 1 })
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testClassSideOwnTraitClassInstanceVariableIsExcluded [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureTraitUser class >> #accessOwnTraitClassVar).
	self assert: result isEmpty
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testClassSideTraitClassInstanceVariableInheritedFromSuperclass [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureTraitUserLeaf class >> #accessInheritedTraitClassVar).
	self assert: result equals: (Dictionary newFrom: { #traitClassVar -> 1 })
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testTraitVariableInheritedFromGrandparent [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureTraitUserGrandLeaf >> #accessGrandparentTraitVar).
	self assert: result equals: (Dictionary newFrom: { #traitVar -> 2 })
]

{ #category : 'tests' }
MtInheritedVariableAccessAnalyzerTest >> testClassSideTraitClassInstanceVariableInheritedFromGrandparent [
	| result |
	result := MtInheritedVariableAccessAnalyzer inheritedVariablesOf:
		(MtInheritedVariableAnalyzerFixtureTraitUserGrandLeaf class >> #accessGrandparentTraitClassVar).
	self assert: result equals: (Dictionary newFrom: { #traitClassVar -> 2 })
]
