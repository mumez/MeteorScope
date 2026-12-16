"
I verify the meteor score entries (MtMeteorClassScoreEntry, MtMeteorMethodScoreEntry): that they take their risk grade, points and weight from the rule, record the worst method's selector and side, convert to a plain Dictionary for STON or JSON, and expose no setters.
"
Class {
	#name : 'MtMeteorScoreEntryTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScoreEntryTest >> argumentsRule [
	^ MtMeteorScoreRule
		  name: #numberOfArguments
		  unit: #method
		  valueSelectors: #( #numberOfArguments )
		  thresholds: #( 4 5 7 )
]

{ #category : 'private' }
MtMeteorScoreEntryTest >> variablesRule [
	^ MtMeteorScoreRule
		  name: #numberOfVariables
		  unit: #class
		  valueSelectors: #( #numberOfVariables )
		  thresholds: #( 5 8 12 )
]

{ #category : 'tests' }
MtMeteorScoreEntryTest >> testClassEntry [
	| rule entry |
	rule := self variablesRule.
	rule weight: 2.0.
	entry := MtMeteorClassScoreEntry rule: rule value: 9.
	self assert: entry ruleName equals: #numberOfVariables.
	self assert: entry unit equals: #class.
	self assert: entry isClassEntry.
	self deny: entry isMethodEntry.
	self assert: entry value equals: 9.
	self assert: entry riskGrade equals: #middle.
	self assert: entry points equals: 6.
	self assert: entry weight equals: 2.0
]

{ #category : 'tests' }
MtMeteorScoreEntryTest >> testClassEntryAsDictionary [
	self
		assert: (MtMeteorClassScoreEntry rule: self variablesRule value: 5) asDictionary
		equals: (Dictionary newFrom: {
					 (#unit -> #class).
					 (#value -> 5).
					 (#riskGrade -> #low).
					 (#points -> 1).
					 (#weight -> 1.0) })
]

{ #category : 'tests' }
MtMeteorScoreEntryTest >> testMethodEntry [
	| entry |
	entry := MtMeteorMethodScoreEntry
		         rule: self argumentsRule
		         worstMethod: MtMeteorScoreFixture >> #args14:b:c:d:e:f:g:h:i:j:k:l:m:n:
		         value: 14
		         otherMiddleOrHighRiskMethodsCount: 3.
	self assert: entry unit equals: #method.
	self assert: entry isMethodEntry.
	self assert: entry riskGrade equals: #high.
	self assert: entry points equals: 13.5.
	self assert: entry worstSelector equals: #args14:b:c:d:e:f:g:h:i:j:k:l:m:n:.
	self assert: entry worstSide equals: #instance.
	self assert: entry otherMiddleOrHighRiskMethodsCount equals: 3
]

{ #category : 'tests' }
MtMeteorScoreEntryTest >> testMethodEntryAsDictionary [
	| dictionary |
	dictionary := (MtMeteorMethodScoreEntry
		               rule: self argumentsRule
		               worstMethod: MtMeteorScoreFixture class >> #classArgs7:b:c:d:e:f:g:
		               value: 7
		               otherMiddleOrHighRiskMethodsCount: 0) asDictionary.
	self
		assert: dictionary keys asSet
		equals: #( #unit #value #riskGrade #points #weight #worstSelector #worstSide #otherMiddleOrHighRiskMethodsCount ) asSet.
	self assert: (dictionary at: #worstSide) equals: #class.
	self assert: (dictionary at: #points) equals: 9
]

{ #category : 'tests' }
MtMeteorScoreEntryTest >> testNoSetters [
	MtMeteorMethodScoreEntry allInstVarNames do: [ :each |
		self deny: (MtMeteorMethodScoreEntry canUnderstand: (each , ':') asSymbol) ]
]
