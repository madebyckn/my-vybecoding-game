extends StaticBody3D
## Shared apartment time advances only during gameplay.
var delay: float = 0.0
var rate: float = 1.
var offset: float = 0.
var stopped: bool = false
var _phase: float = randf_range(0.0, TAU)
var _period: float = randf_range(3.08, 3.2)


func set_evening(seconds: float, elapsed: float) -> void:
	if stopped:
		return
	seconds = seconds * rate + offset - delay
	$Minute.rotation.z = -TAU * fmod(seconds, 3600.0) / 3600.0
	$Hour.rotation.z = -TAU * fmod(seconds, 43200.0) / 43200.0
	$Pendulum.rotation.z = 0.076 * sin(elapsed * _period + _phase)
