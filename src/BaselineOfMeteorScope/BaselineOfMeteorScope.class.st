Class {
	#name : 'BaselineOfMeteorScope',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfMeteorScope'
}

{ #category : 'baselines' }
BaselineOfMeteorScope >> baseline: spec [
	<baseline>

	spec for: #common do: [
		"Packages"
		spec
			package: 'MeteorScope-Core';
			package: 'MeteorScope-Tests' with: [ spec requires: #('MeteorScope-Core') ].

		"Groups"
		spec
			group: 'Core' with: #('MeteorScope-Core');
			group: 'Tests' with: #('MeteorScope-Tests');
			group: 'all' with: #('Core' 'Tests');
			group: 'default' with: #('Core') ]
]
