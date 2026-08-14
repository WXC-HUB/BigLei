class_name MinefieldEventBus
extends Node

signal event_started(event: Dictionary)
signal event_completed(event: Dictionary)
signal queue_drained

var auto_complete := false
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _processing := false

func enqueue(kind: StringName, payload: Dictionary, resolver: Callable) -> void:
	_queue.append({"kind": kind, "payload": payload, "resolver": resolver})
	if not _processing:
		_dispatch_next()

func complete_current() -> void:
	if not _processing or _current.is_empty():
		return
	event_completed.emit(_public_event(_current))
	_current = {}
	_processing = false
	_dispatch_next()

func clear_pending() -> void:
	_queue.clear()

func reset() -> void:
	_queue.clear()
	_current = {}
	_processing = false

func is_busy() -> bool:
	return _processing or not _queue.is_empty()

func pending_count() -> int:
	return _queue.size() + (1 if _processing else 0)

func _dispatch_next() -> void:
	if _processing:
		return
	if _queue.is_empty():
		queue_drained.emit()
		return
	_current = _queue.pop_front()
	_processing = true
	_current.resolver.call()
	event_started.emit(_public_event(_current))
	if auto_complete:
		complete_current()

func _public_event(source: Dictionary) -> Dictionary:
	return {"kind": source.kind, "payload": source.payload}
