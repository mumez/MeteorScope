"
I am the score of one class item of the meteor score (e.g. totalMethods): the class's own value graded by a class rule, with the weighted points it earns.

Responsibility:
- Hold the score of a class rule applied to a class (see MtMeteorScoreEntry)

Collaborators:
- MtMeteorScoreRule: a class rule (#isClassRule) that grades my value and computes my points
- MtMeteorClassScorer: creates me in #breakdown for each penalized class item

Public API and Key Messages:
- MtMeteorClassScoreEntry class >> rule: aRule value: aNumber - my score for aNumber; aRule must grade aNumber (not below its low threshold)
- #unit - always #class
- the readers and #asDictionary of MtMeteorScoreEntry

Example:
  rule := MtMeteorScoreRule name: #numberOfVariables unit: #class valueSelectors: #(#numberOfVariables) thresholds: #(5 8 12).
  entry := MtMeteorClassScoreEntry rule: rule value: 9.
  entry riskGrade.  ""#middle""
  entry points.  ""3.0""

Internal Representation:
- See MtMeteorScoreEntry; I add no state
"
Class {
	#name : 'MtMeteorClassScoreEntry',
	#superclass : 'MtMeteorScoreEntry',
	#category : 'MeteorScope-Scorer',
	#package : 'MeteorScope-Scorer'
}

{ #category : 'instance creation' }
MtMeteorClassScoreEntry class >> rule: aRule value: aNumber [
	^ self new
		  initRule: aRule
		  value: aNumber
		  points: (aRule classItemPointsOf: aNumber);
		  yourself
]

{ #category : 'accessing' }
MtMeteorClassScoreEntry >> unit [
	^ #class
]
