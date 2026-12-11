"
I am a fixture class defined in MeteorScope-Tests and extended by MeteorScope-Tests-ReporterFixture. My own 7-argument method makes my score 9 within MeteorScope-Tests, and the 7-argument extension method of MeteorScope-Tests-ReporterFixture makes the score of my extension part 9 within that package, so MtMeteorScoreReporterTest can check that the package name breaks the tie between two parts of the same class.
"
Class {
	#name : 'MtMeteorScoreReporterFixtureExtensionTarget',
	#superclass : 'Object',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'examples' }
MtMeteorScoreReporterFixtureExtensionTarget >> args7: a b: b c: c d: d e: e f: f g: g [
	^ a
]
