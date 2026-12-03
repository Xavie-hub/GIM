extends Node
class_name SoundEventBus

## Shared sound-event contract for enemies. The Crawler listens through its
## report_sound(position, intensity) method in the playable prototype.

signal sound_emitted(world_position: Vector3, intensity: float)

func emit_sound(world_position: Vector3, intensity: float) -> void:
	sound_emitted.emit(world_position, intensity)
