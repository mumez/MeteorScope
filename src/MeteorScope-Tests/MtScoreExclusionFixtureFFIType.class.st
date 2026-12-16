"
I am a fixture class that plays an FFI type class: I subclass MtScoreExclusionFixtureFFIRoot, the stand-in FFI type root, and am used to verify MtMeteorScoreExclusion's #isFFIType: and #exclusionReasonsOfClass: when MtScoreExclusionFixtureFFIRoot is passed to #ffiTypeRoots:.
"
Class {
	#name : 'MtScoreExclusionFixtureFFIType',
	#superclass : 'MtScoreExclusionFixtureFFIRoot',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}
