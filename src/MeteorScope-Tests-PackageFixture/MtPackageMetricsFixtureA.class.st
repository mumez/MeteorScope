"
I am a fixture class defined in the MeteorScope-Tests-PackageFixture package, with a known shape (2 instance-side methods of 2 and 4 lines, 1 class-side method of 2 lines) used to verify MtPackageMetrics.
"
Class {
	#name : 'MtPackageMetricsFixtureA',
	#superclass : 'Object',
	#category : 'MeteorScope-Tests-PackageFixture',
	#package : 'MeteorScope-Tests-PackageFixture'
}

{ #category : 'examples' }
MtPackageMetricsFixtureA class >> classMethod [
	^ 1
]

{ #category : 'examples' }
MtPackageMetricsFixtureA >> twoLineMethod [
	^ 1
]

{ #category : 'examples' }
MtPackageMetricsFixtureA >> fourLineMethod: x [
	| y |
	y := x + 1.
	^ y * 2
]
