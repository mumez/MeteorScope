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
			package: 'MeteorScope-Scorer' with: [ spec requires: #('MeteorScope-Core') ];
			package: 'MeteorScope-Reporter' with: [ spec requires: #('MeteorScope-Scorer') ];
			package: 'MeteorScope-Tests' with: [ spec requires: #('MeteorScope-Core' 'MeteorScope-Scorer' 'MeteorScope-Reporter') ];
			package: 'MeteorScope-Tests-PackageFixture' with: [ spec requires: #('MeteorScope-Tests') ];
			package: 'MeteorScope-Tests-ReporterFixture' with: [ spec requires: #('MeteorScope-Tests') ].

		"Groups"
		spec
			group: 'Core' with: #('MeteorScope-Core');
			group: 'Scorer' with: #('MeteorScope-Scorer');
			group: 'Reporter' with: #('MeteorScope-Reporter');
			group: 'Tests' with: #('MeteorScope-Tests' 'MeteorScope-Tests-PackageFixture' 'MeteorScope-Tests-ReporterFixture');
			group: 'all' with: #('Core' 'Scorer' 'Reporter' 'Tests');
			group: 'default' with: #('Core' 'Scorer' 'Reporter') ]
]
