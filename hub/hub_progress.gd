class_name HubProgress
extends RefCounted

## Session state for the prologue. A permanent profile can own this state later.
var flower_met: bool = false
var trial_completed: bool = false
var last_expedition: ExpeditionResult
var completed_expeditions: int = 0
