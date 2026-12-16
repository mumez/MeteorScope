"
I am a fixture class, a direct subclass of Model, used as the root of a known three-level inheritance chain inside the MeteorScope project to verify MtClassMetrics>>#depthInProject.

My superclass Model lives in another project (System-Model, i.e. project System) and itself has superclasses (Object, ProtoObject), so my #depthInProject (0) differs from my #inheritanceDepth (3).
"
Class {
	#name : 'MtClassMetricsFixtureProjectDepthRoot',
	#superclass : 'Model',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}
