"
I am the abstract formatter of one MtMeteorScoreReport: my subclasses write the report as a String in one format, and I write that String to a file.

Responsibility:
- Hold the report I format (#on:)
- Define the protocol of a formatter: #format answers the report as a String (subclass responsibility)
- Write the formatted report as UTF-8 to a temporary sibling file that then replaces an existing file, so a failed write leaves the old file in place; refuse a directory (#writeTo:)
- Round the numbers of the report to one decimal for output (#round:)

Collaborators:
- MtMeteorScoreReport: the report I format
- MtMeteorScoreJsonFormatter, MtMeteorScoreCsvFormatter: my concrete subclasses
- MtMeteorScoreReport: also creates us (#jsonFormatter, #csvFormatter)
- FileReference: the output file (#asFileReference accepts a path String too)

Public API and Key Messages:
- MtMeteorScoreFormatter class >> on: aReport - a formatter of aReport (on a concrete subclass)
- #report - the report
- #format - the report as a String (subclass responsibility)
- #writeTo: aFileOrPath - write #format as UTF-8 and answer the FileReference

Example:
  (MtMeteorScope packageNameMatches: 'Soil*') reporter buildReport csvFormatter writeTo: 'soil.csv'.

Internal Representation:
- report - the MtMeteorScoreReport I format
"
Class {
	#name : 'MtMeteorScoreFormatter',
	#superclass : 'Object',
	#instVars : [
		'report'
	],
	#category : 'MeteorScope-Reporter',
	#package : 'MeteorScope-Reporter'
}

{ #category : 'testing' }
MtMeteorScoreFormatter class >> isAbstract [
	^ self = MtMeteorScoreFormatter
]

{ #category : 'instance creation' }
MtMeteorScoreFormatter class >> on: aReport [
	^ self new
		  setReport: aReport;
		  yourself
]

{ #category : 'actions' }
MtMeteorScoreFormatter >> format [
	"Answer my report as a String."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
MtMeteorScoreFormatter >> report [
	^ report
]

{ #category : 'private' }
MtMeteorScoreFormatter >> round: aNumber [
	"Round to one decimal without the Float artifacts of roundTo: 0.1 (e.g. 0.30000000000000004)."

	aNumber ifNil: [ ^ nil ].
	^ (aNumber * 10) rounded / 10.0
]

{ #category : 'private' }
MtMeteorScoreFormatter >> setReport: aReport [
	report := aReport
]

{ #category : 'actions' }
MtMeteorScoreFormatter >> writeTo: aFileOrPath [
	"Write my report formatted as UTF-8 to a temporary sibling file, then let it replace an existing file, so that a failed write leaves the old file in place. Refuse a directory. Answer the FileReference."

	| file contents temporary |
	file := aFileOrPath asFileReference.
	file isDirectory ifTrue: [ ^ self error: 'cannot write the report to a directory: ' , file fullName ].
	contents := self format.
	temporary := file parent / (file basename , '.tmp').
	temporary ensureDelete.
	[ temporary writeStreamDo: [ :stream | stream nextPutAll: contents ] ] ifCurtailed: [ temporary ensureDelete ].
	file ensureDelete.
	temporary moveTo: file.
	^ file
]
