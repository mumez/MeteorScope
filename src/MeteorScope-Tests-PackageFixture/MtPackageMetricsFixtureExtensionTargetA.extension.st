Extension { #name : 'MtPackageMetricsFixtureExtensionTargetA' }

{ #category : '*MeteorScope-Tests-PackageFixture' }
MtPackageMetricsFixtureExtensionTargetA class >> classSideExtension [
	^ 1
]

{ #category : '*MeteorScope-Tests-PackageFixture' }
MtPackageMetricsFixtureExtensionTargetA >> instanceSideExtension [
	^ 1
]

{ #category : '*MeteorScope-Tests-PackageFixture' }
MtPackageMetricsFixtureExtensionTargetA >> argsExtension: w b: x c: y d: z [
	^ w + x + y + z
]
