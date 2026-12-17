"
I verify MtMeteorScope, the facade for the default meteor score workflow: its instance creation extensions from MeteorScope-Scorer (#packageNameMatches:, #packages:, #on:), #scorer and #scorer:, and the report extensions from MeteorScope-Reporter (#reporter, #reportJson, #reportJsonTo:, #reportCsv, #reportCsvTo:), which use one MtMeteorScoreReporter with the default filters, kept until #scorer: replaces the scorer; settings changed through #scorer still show in the next report. I also check that MeteorScope-Core defines the class but none of its methods.

I score the MeteorScope-Tests-ReporterFixture package (see MtMeteorScoreReporterTest), a test package, so #scope sets shouldExcludeTestRelatedClasses: false through #scorer: with the default filters (minScore 10) it lists MtMeteorScoreReporterFixtureAlpha (21), Bravo (12), Charlie (12) and Delta (10).
"
Class {
	#name : 'MtMeteorScopeTest',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'private' }
MtMeteorScopeTest >> fixturePackage [
	^ self packageOrganizer packageNamed: 'MeteorScope-Tests-ReporterFixture'
]

{ #category : 'private' }
MtMeteorScopeTest >> scope [
	"The fixture package is a test package, so its classes are scored with shouldExcludeTestRelatedClasses: false."

	| scope |
	scope := MtMeteorScope packages: { self fixturePackage }.
	scope scorer shouldExcludeTestRelatedClasses: false.
	^ scope
]

{ #category : 'tests' }
MtMeteorScopeTest >> testOn [
	| scorer scope |
	scorer := MtMeteorScorer packages: { self fixturePackage }.
	scope := MtMeteorScope on: scorer.
	self assert: scope scorer identicalTo: scorer.
	self assert: scope reporter scorer identicalTo: scorer
]

{ #category : 'tests' }
MtMeteorScopeTest >> testCoreDefinesNoMethods [
	| methods |
	self assert: MtMeteorScope package name equals: 'MeteorScope-Core'.
	methods := MtMeteorScope methods , MtMeteorScope class methods.
	self deny: methods isEmpty.
	methods do: [ :each | self deny: each package name equals: 'MeteorScope-Core' ].
	self assert: (MtMeteorScope >> #scorer) package name equals: 'MeteorScope-Scorer'.
	self assert: (MtMeteorScope class >> #packages:) package name equals: 'MeteorScope-Scorer'.
	self assert: (MtMeteorScope >> #reportJson) package name equals: 'MeteorScope-Reporter'
]

{ #category : 'tests' }
MtMeteorScopeTest >> testPackageNameMatches [
	| scope |
	scope := MtMeteorScope packageNameMatches: 'MeteorScope-Tests-ReporterFixture'.
	self assert: scope scorer class equals: MtMeteorScorer.
	self
		assert: (scope scorer collector packageResults collect: [ :each | each subject ]) asArray
		equals: { self fixturePackage }
]

{ #category : 'tests' }
MtMeteorScopeTest >> testPackages [
	| scope |
	scope := self scope.
	self assert: scope scorer class equals: MtMeteorScorer.
	self
		assert: (scope scorer collector packageResults collect: [ :each | each subject ]) asArray
		equals: { self fixturePackage }
]

{ #category : 'tests' }
MtMeteorScopeTest >> testReportCsv [
	| scope |
	scope := self scope.
	self assert: scope reportCsv equals: scope reporter reportCsv.
	self assert: scope reportCsv lines size equals: 5
]

{ #category : 'tests' }
MtMeteorScopeTest >> testReportCsvTo [
	| scope file |
	scope := self scope.
	file := FileSystem memory / 'scope.csv'.
	scope reportCsvTo: file.
	self assert: file contents equals: scope reportCsv
]

{ #category : 'tests' }
MtMeteorScopeTest >> testReportJson [
	| scope classes |
	scope := self scope.
	self assert: scope reportJson equals: scope reporter reportJson.
	classes := (STONJSON fromString: scope reportJson) at: 'classes'.
	self
		assert: (classes collect: [ :each | each at: 'class' ]) asArray
		equals: #( 'MtMeteorScoreReporterFixtureAlpha' 'MtMeteorScoreReporterFixtureBravo' 'MtMeteorScoreReporterFixtureCharlie' 'MtMeteorScoreReporterFixtureDelta' )
]

{ #category : 'tests' }
MtMeteorScopeTest >> testReportJsonTo [
	| scope file |
	scope := self scope.
	file := FileSystem memory / 'scope.json'.
	scope reportJsonTo: file.
	self assert: file contents equals: scope reportJson
]

{ #category : 'tests' }
MtMeteorScopeTest >> testReporterIsKeptWithDefaults [
	| scope reporter |
	scope := self scope.
	reporter := scope reporter.
	self assert: reporter class equals: MtMeteorScoreReporter.
	self assert: reporter scorer identicalTo: scope scorer.
	self assert: reporter minScore equals: 10.
	self assert: reporter worstCount isNil.
	self assert: reporter topPercent isNil.
	self assert: scope reporter identicalTo: reporter.
	(scope reporter worst: 3) minScore: 0.
	self assert: scope reporter worstCount isNil.
	self assert: scope reporter minScore equals: 10
]

{ #category : 'tests' }
MtMeteorScopeTest >> testScorerResetsReporter [
	| scope reporter scorer |
	scope := self scope.
	reporter := scope reporter.
	scorer := MtMeteorScorer packages: { self fixturePackage }.
	scope scorer: scorer.
	self assert: scope scorer identicalTo: scorer.
	self deny: scope reporter identicalTo: reporter.
	self assert: scope reporter scorer identicalTo: scorer
]

{ #category : 'tests' }
MtMeteorScopeTest >> testScorerSettingsShowInReports [
	| scope parsed excluded |
	scope := self scope.
	(scope scorer rules detect: [ :each | each name = #numberOfArguments ]) weight: 2.0.
	parsed := STONJSON fromString: scope reportJson.
	self assert: ((parsed at: 'classes') first at: 'score') equals: 33.0.
	scope scorer shouldExcludeExtensions: true.
	parsed := STONJSON fromString: scope reportJson.
	excluded := (parsed at: 'excluded') detect: [ :each |
		            (each at: 'class') = 'MtMeteorScoreReporterFixtureExtensionTarget' ].
	self assert: (excluded at: 'reasons') asArray equals: #( 'extension' ).
	self assert: (((parsed at: 'summary') at: 'excludedByReason') at: 'extension') equals: 1
]

{ #category : 'tests' }
MtMeteorScopeTest >> testTestRelatedClassesAreExcludedByDefault [
	| parsed |
	parsed := STONJSON fromString: (MtMeteorScope packages: { self fixturePackage }) reportJson.
	self assert: (parsed at: 'classes') isEmpty.
	self assert: (((parsed at: 'summary') at: 'excludedByReason') at: 'testRelated') equals: 13
]
