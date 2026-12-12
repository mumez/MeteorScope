Extension { #name : 'MtMeteorScope' }

{ #category : '*MeteorScope-Reporter' }
MtMeteorScope >> reportCsv [
	^ self reporter reportCsv
]

{ #category : '*MeteorScope-Reporter' }
MtMeteorScope >> reportCsvTo: aFileOrPath [
	^ self reporter reportCsvTo: aFileOrPath
]

{ #category : '*MeteorScope-Reporter' }
MtMeteorScope >> reportJson [
	^ self reporter reportJson
]

{ #category : '*MeteorScope-Reporter' }
MtMeteorScope >> reportJsonTo: aFileOrPath [
	^ self reporter reportJsonTo: aFileOrPath
]

{ #category : '*MeteorScope-Reporter' }
MtMeteorScope >> reporter [
	"A reporter with the default filters, created once and kept, so that successive reports (e.g. JSON then CSV) share it. Settings changed through #scorer still show in the next report, since the reporter computes the scores per request. Its filter messages answer copies and leave it unchanged."

	^ reporter ifNil: [ reporter := MtMeteorScoreReporter on: self scorer ]
]
