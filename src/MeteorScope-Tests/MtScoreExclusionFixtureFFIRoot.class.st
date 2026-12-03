"
I am a fixture class standing in for an FFI type root (such as ExternalStructure or FFIEnumeration) so that MtClassMetrics' FFI type test (#isFFIType, with me passed to #ffiTypeRoots:) can be verified without defining real FFI type classes. I am not an FFI type myself: only my subclasses are.
"
Class {
	#name : 'MtScoreExclusionFixtureFFIRoot',
	#superclass : 'Object',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}
