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
	"A new reporter with the default filters on each send, so that settings changed through #scorer show in the next report."

	self scorer ifNil: [
		^ self error: 'MtMeteorScope has no scorer: create it with packageNameMatches:, packages: or collector:' ].
	^ MtMeteorScoreReporter on: self scorer
]
