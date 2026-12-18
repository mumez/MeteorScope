"
I am the abstract superclass of the meteor score report tests (MtMeteorScoreReporterTest, MtMeteorScoreJsonFormatterTest, MtMeteorScoreCsvFormatterTest). I hold their helpers to score the fixture package and find its classes in a report.

I score the MeteorScope-Tests-ReporterFixture package with the default rules. It is a test package, so #scorer sets shouldExcludeTestRelatedClasses: false (otherwise every class would be excluded as #testRelated). Its class results score (ascending) 0 0 0 1 3 4 9 9.5 10 12 12 21:
- MtMeteorScoreReporterFixtureAlpha 21, Bravo 12, Charlie 12 (class side), Delta 10, Echo 9.5, the extension part of MtMeteorScoreReporterFixtureExtensionTarget 9, Hotel 4, Foxtrot 3, Golf 1, ZeroA / ZeroB / ZeroC 0
- MtMeteorScoreReporterFixtureTrait is excluded (#trait)
So the summary is classCount 12, zeroScoreRatio 0.25, p50 9, p90 12, p95 21, p99 21, max 21, minScoreCount 4 and excludedCount 1. The fixture classes are looked up by name, because the fixture package is loaded after this one.
"
Class {
	#name : 'MtMeteorScoreReportTestCase',
	#superclass : 'TestCase',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}

{ #category : 'testing' }
MtMeteorScoreReportTestCase class >> isAbstract [
	^ self = MtMeteorScoreReportTestCase
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> classRowNamed: aSuffix in: aDictionary [
	^ (aDictionary at: 'classes') detect: [ :each | (each at: 'class') = (self fixtureName: aSuffix) ]
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> classScorerNamed: aSuffix in: aReport [
	^ aReport classScorers detect: [ :each | each subject = (self fixtureClass: aSuffix) ]
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> fixtureClass: aSuffix [
	^ self class environment at: (self fixtureName: aSuffix) asSymbol
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> fixtureName: aSuffix [
	^ 'MtMeteorScoreReporterFixture' , aSuffix
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> fixturePackage [
	^ self packageOrganizer packageNamed: 'MeteorScope-Tests-ReporterFixture'
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> namesOf: aReporter [
	^ (aReporter buildReport classScorers collect: [ :each | each subject name asString ]) asArray
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> namesOfSuffixes: anArray [
	^ anArray collect: [ :each | self fixtureName: each ]
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> reporter [
	^ MtMeteorScoreReporter on: self scorer
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> ruleNamed: aSymbol of: aScorer [
	^ aScorer rules detect: [ :each | each name = aSymbol ]
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> scorer [
	"The fixture package is a test package, so its classes are scored with shouldExcludeTestRelatedClasses: false."

	^ (MtMeteorScorer packages: { self fixturePackage })
		  shouldExcludeTestRelatedClasses: false;
		  yourself
]

{ #category : 'private' }
MtMeteorScoreReportTestCase >> scoredExclusion [
	^ MtMeteorScoreExclusion new
		  shouldExcludeTestRelatedClasses: false;
		  yourself
]
