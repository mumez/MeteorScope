"
I am a fixture SharedPool subclass with three class variables, used to verify that MtMeteorClassScorer exempts shared pools from the classSideState item: a plain class with three class variables (MtMeteorScoreFixture) earns a point there, while I score 0.
"
Class {
	#name : 'MtMeteorScoreFixtureSharedPool',
	#superclass : 'SharedPool',
	#classVars : [
		'ConstantA',
		'ConstantB',
		'ConstantC'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}
