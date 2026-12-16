"
I am a fixture class, a direct subclass of MtMeteorScoreFixtureDepth3, so my depthInProject is 4 (MtMeteorScoreFixtureDepth3, MtClassMetricsFixtureProjectDepthLeaf, MtClassMetricsFixtureProjectDepthMiddle and MtClassMetricsFixtureProjectDepthRoot are all in MeteorScope). Used to verify that MtMeteorClassScorer grades the depthInProject item: low risk, 1 point, and nothing else.
"
Class {
	#name : 'MtMeteorScoreFixtureDepth4',
	#superclass : 'MtMeteorScoreFixtureDepth3',
	#category : 'MeteorScope-Tests',
	#package : 'MeteorScope-Tests'
}
