Extension { #name : 'MtMeteorScope' }

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope class >> collector: aCollector [
	^ self new
		  setScorer: (MtMeteorScorer collector: aCollector);
		  yourself
]

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope class >> packageNameMatches: aPattern [
	^ self new
		  setScorer: (MtMeteorScorer packageNameMatches: aPattern);
		  yourself
]

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope class >> packages: aCollectionOfPackages [
	^ self new
		  setScorer: (MtMeteorScorer packages: aCollectionOfPackages);
		  yourself
]

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope >> scorer [
	^ scorer
]

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope >> setScorer: aMeteorScorer [
	scorer := aMeteorScorer
]
