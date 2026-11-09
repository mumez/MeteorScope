Class {
	#name : 'BaselineOfMtMetrics',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfMtMetrics'
}

{ #category : 'baselines' }
BaselineOfMtMetrics >> baseline: spec [
	<baseline>

	spec for: #common do: [
		"Packages"
		spec
			package: 'MtMetrics-Core';
			package: 'MtMetrics-Tests' with: [ spec requires: #('MtMetrics-Core') ].

		"Groups"
		spec
			group: 'Core' with: #('MtMetrics-Core');
			group: 'Tests' with: #('MtMetrics-Tests');
			group: 'all' with: #('Core' 'Tests');
			group: 'default' with: #('Core') ]
]
