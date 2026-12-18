"
I record the result of one MtMeteorClassScorer for an MtMeteorScoreReport: its breakdown, extension flag and exclusion reasons, taken once when I am created, so that the report does not change when the scorer's rules or exclusion policy change in place.

Responsibility:
- Take the breakdown, the extension flag and the exclusion reasons of a class scorer once (#of:)
- Answer them, the score (the sum of the breakdown points) and whether the class result is excluded (some exclusion reason)
- Order records for a report: by score descending, then class name, then package name (#precedes:), or by class name then package name (#namePrecedes:)

Collaborators:
- MtMeteorClassScorer: the class scorer I record
- MtMeteorScoreReport: holds one of me per class scorer of its scorer

Public API and Key Messages:
- MtMeteorClassScoreRecord class >> of: aClassScorer - a record of aClassScorer's current result
- #classScorer, #subject, #package - the class scorer, its class and its package
- #breakdown, #score, #isExtension, #exclusionReasons, #isExcluded
- #precedes: aRecord, #namePrecedes: aRecord - the report orders

Example:
  record := MtMeteorClassScoreRecord of: (MtMeteorScorer classScorerOf: OrderedCollection).
  record score.
  record breakdown.

Internal Representation:
- classScorer - the MtMeteorClassScorer I record
- breakdown - its breakdown (rule name -> MtMeteorScoreEntry), empty when it is excluded
- isExtension - true if its package only extends its class
- exclusionReasons - an Array of its exclusion reasons, empty when it is not excluded
"
Class {
	#name : 'MtMeteorClassScoreRecord',
	#superclass : 'Object',
	#instVars : [
		'classScorer',
		'breakdown',
		'isExtension',
		'exclusionReasons'
	],
	#category : 'MeteorScope-Reporter',
	#package : 'MeteorScope-Reporter'
}

{ #category : 'instance creation' }
MtMeteorClassScoreRecord class >> of: aClassScorer [
	^ self new
		  setClassScorer: aClassScorer;
		  yourself
]

{ #category : 'accessing' }
MtMeteorClassScoreRecord >> breakdown [
	^ breakdown
]

{ #category : 'accessing' }
MtMeteorClassScoreRecord >> classScorer [
	^ classScorer
]

{ #category : 'accessing' }
MtMeteorClassScoreRecord >> exclusionReasons [
	^ exclusionReasons
]

{ #category : 'testing' }
MtMeteorClassScoreRecord >> isExcluded [
	^ self exclusionReasons notEmpty
]

{ #category : 'testing' }
MtMeteorClassScoreRecord >> isExtension [
	^ isExtension
]

{ #category : 'testing' }
MtMeteorClassScoreRecord >> namePrecedes: aRecord [
	"True if I come before aRecord by class name, then by package name."

	self subject name = aRecord subject name ifFalse: [ ^ self subject name < aRecord subject name ].
	^ self package name < aRecord package name
]

{ #category : 'accessing' }
MtMeteorClassScoreRecord >> package [
	^ self classScorer package
]

{ #category : 'testing' }
MtMeteorClassScoreRecord >> precedes: aRecord [
	"True if I come before aRecord by score descending, then by class name, then by package name."

	self score = aRecord score ifFalse: [ ^ self score > aRecord score ].
	^ self namePrecedes: aRecord
]

{ #category : 'accessing' }
MtMeteorClassScoreRecord >> score [
	"The same as the class scorer's score, without recomputing its breakdown."

	^ self breakdown values inject: 0 into: [ :sum :each | sum + each points ]
]

{ #category : 'private' }
MtMeteorClassScoreRecord >> setClassScorer: aClassScorer [
	classScorer := aClassScorer.
	breakdown := aClassScorer breakdown.
	isExtension := aClassScorer isExtension.
	exclusionReasons := aClassScorer exclusionReasons asArray
]

{ #category : 'accessing' }
MtMeteorClassScoreRecord >> subject [
	^ self classScorer subject
]
