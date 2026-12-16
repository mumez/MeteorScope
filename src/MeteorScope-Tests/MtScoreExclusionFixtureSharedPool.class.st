"
I am a fixture SharedPool subclass holding constants in class variables, used to verify MtMeteorScoreExclusion's #isSharedPool: (and that a shared pool is not excluded from the score as a whole).
"
Class {
	#name : 'MtScoreExclusionFixtureSharedPool',
	#superclass : 'SharedPool',
	#classVars : [
		'ConstantA',
		'ConstantB'
	],
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}
