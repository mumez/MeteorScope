"
I verify MtMeteorScoreRule: grading a value against the low/middle/high risk thresholds (at and just below each boundary), the grade points with the overflow beyond the high threshold (+3 per doubling of it), the spread of a method item and its cap of 9, weighting, and reading a rule's value from a metrics facade (summing several selectors, counting a collection by its size).
"
Class {
	#name : 'MtMeteorScoreRuleTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScoreRuleTest >> argumentsRule [
	^ MtMeteorScoreRule
		  name: #numberOfArguments
		  unit: #method
		  valueSelectors: #( #numberOfArguments )
		  thresholds: #( 4 5 7 )
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testAccessors [
	| rule |
	rule := self argumentsRule.
	self assert: rule name equals: #numberOfArguments.
	self assert: rule unit equals: #method.
	self assert: rule valueSelectors equals: #( #numberOfArguments ).
	self assert: rule thresholds equals: #( 4 5 7 ).
	self assert: rule weight equals: 1.0.
	self deny: rule exemptsSharedPools.
	self assert: rule isMethodRule.
	self deny: rule isClassRule
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testGradeBoundaries [
	| rule |
	rule := self argumentsRule.
	self assert: (rule riskGradeOf: 0) isNil.
	self assert: (rule riskGradeOf: 3) isNil.
	self assert: (rule riskGradeOf: 4) equals: #low.
	self assert: (rule riskGradeOf: 5) equals: #middle.
	self assert: (rule riskGradeOf: 6) equals: #middle.
	self assert: (rule riskGradeOf: 7) equals: #high.
	self assert: (rule riskGradeOf: 100) equals: #high
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testIsMiddleOrHighRisk [
	| rule |
	rule := self argumentsRule.
	self deny: (rule isMiddleOrHighRisk: 4).
	self assert: (rule isMiddleOrHighRisk: 5).
	self assert: (rule isMiddleOrHighRisk: 7)
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testPointsAtGradeBoundaries [
	| rule |
	rule := self argumentsRule.
	self assert: (rule pointsOf: 3) equals: 0.
	self assert: (rule pointsOf: 4) equals: 1.
	self assert: (rule pointsOf: 5) equals: 3.
	self assert: (rule pointsOf: 6) equals: 3.
	self assert: (rule pointsOf: 7) equals: 9
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testPointsOverflowBeyondC [
	"Each doubling of the high threshold adds 3 points: 7 -> 9, 14 -> 12, 28 -> 15, 56 -> 18."

	| rule |
	rule := self argumentsRule.
	self assert: (rule pointsOf: 13) equals: 9.
	self assert: (rule pointsOf: 14) equals: 12.
	self assert: (rule pointsOf: 27) equals: 12.
	self assert: (rule pointsOf: 28) equals: 15.
	self assert: (rule pointsOf: 56) equals: 18
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testPointsOverflowWithNonDividingThreshold [
	"totalMethods (c = 100): Form's 249 -> 12, Morph's 921 -> 18 (as in the survey's simulate.py)."

	| rule |
	rule := MtMeteorScoreRule
		        name: #totalMethods
		        unit: #class
		        valueSelectors: #( #numberOfMethods #numberOfClassMethods )
		        thresholds: #( 30 50 100 ).
	self assert: (rule pointsOf: 249) equals: 12.
	self assert: (rule pointsOf: 921) equals: 18
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testSpreadPoints [
	| rule |
	rule := self argumentsRule.
	self assert: (rule spreadPointsFor: 0) equals: 0.
	self assert: (rule spreadPointsFor: 1) equals: 1 / 2.
	self assert: (rule spreadPointsFor: 18) equals: 9.
	self assert: (rule spreadPointsFor: 19) equals: 9.
	self assert: (rule spreadPointsFor: 100) equals: 9
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testClassItemPoints [
	| rule |
	rule := self argumentsRule.
	self assert: (rule classItemPointsOf: 14) equals: 12.
	rule weight: 2.0.
	self assert: (rule classItemPointsOf: 14) equals: 24
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testMethodItemPoints [
	| rule |
	rule := self argumentsRule.
	self assert: (rule methodItemPointsOf: 14 consideringSpreadPointsFor: 3) equals: 13.5.
	self assert: (rule methodItemPointsOf: 5 consideringSpreadPointsFor: 40) equals: 12.
	rule weight: 2.0.
	self assert: (rule methodItemPointsOf: 14 consideringSpreadPointsFor: 3) equals: 27
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testValueInSumsSelectors [
	| rule |
	rule := MtMeteorScoreRule
		        name: #classSideState
		        unit: #class
		        valueSelectors: #( #numberOfClassVariables #numberOfClassInstanceVariables )
		        thresholds: #( 3 6 10 ).
	self
		assert: (rule valueIn: (MtClassMetrics on: MtClassMetricsFixtureWithClassSideVariables) collectAll)
		equals: 5
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testValueInCountsCollectionBySize [
	| rule |
	rule := MtMeteorScoreRule
		        name: #numInheritedVariables
		        unit: #method
		        valueSelectors: #( #inheritedVariables )
		        thresholds: #( 3 5 8 ).
	self
		assert: (rule valueIn: (MtMethodMetrics on:
					  MtInheritedVariableAnalyzerFixtureLeaf >> #accessBothInheritedVars) collectAll)
		equals: 2
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testValueInRequiresAMetric [
	| rule |
	rule := MtMeteorScoreRule
		        name: #notAMetric
		        unit: #class
		        valueSelectors: #( #subject )
		        thresholds: #( 1 2 3 ).
	self
		should: [ rule valueIn: (MtClassMetrics on: MtClassMetricsFixtureEmpty) collectAll ]
		raise: KeyNotFound
]

{ #category : 'tests' }
MtMeteorScoreRuleTest >> testGradePoints [
	self
		assert: MtMeteorScoreRule gradePoints
		equals: { (#low -> 1). (#middle -> 3). (#high -> 9) } asDictionary.
	self assert: self argumentsRule gradePoints identicalTo: MtMeteorScoreRule gradePoints
]
