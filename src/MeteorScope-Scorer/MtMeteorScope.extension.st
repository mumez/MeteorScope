Extension { #name : 'MtMeteorScope' }

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope class >> on: aMeteorScorer [
	^ self new
		  scorer: aMeteorScorer;
		  yourself
]

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope class >> packageNameMatches: aPattern [
	^ self on: (MtMeteorScorer packageNameMatches: aPattern)
]

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope class >> packages: aCollectionOfPackages [
	^ self on: (MtMeteorScorer packages: aCollectionOfPackages)
]

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope >> scorer [
	^ scorer
]

{ #category : '*MeteorScope-Scorer' }
MtMeteorScope >> scorer: aMeteorScorer [
	"Forget the reporter (an instance variable used by MeteorScope-Reporter), which reports the previous scorer."

	scorer := aMeteorScorer.
	reporter := nil
]
