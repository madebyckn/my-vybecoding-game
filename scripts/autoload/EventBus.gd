extends Node
## Shared notifications only. Publishers own the state behind each event.

signal interactable_focused(prompt_text: String)
signal interactable_unfocused()
signal interaction_triggered(target_id: String)
signal clue_discovered(clue_id: String)
signal dialogue_requested(dialogue_path: String, title: String)
signal dialogue_finished(dialogue_path: String, title: String)
signal cutscene_started(cutscene_id: String)
signal cutscene_ended(cutscene_id: String)
signal reality_shift_requested(is_surreal: bool, transition_time: float)
signal apartment_state_changed(stage: int)
signal door_knocked(source: String)
signal phone_rang(caller_id: String)
signal reality_event_started(id: String, persistent: bool)
signal reality_event_ended(id: String)
