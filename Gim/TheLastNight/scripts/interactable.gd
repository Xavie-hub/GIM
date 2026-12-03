extends Area3D
class_name Interactable

## Small reusable interaction contract used by pickups, doors, clues, switches,
## puzzle terminals, documents, and memory fragments.

signal interacted(target: Area3D, player: Node)

var world: Node
var stable_id := ""
var kind := "clue"
var display_name := "Interactable"
var data: Dictionary = {}

func configure(world_ref: Node, object_id: String, object_kind: String, label: String, extra: Dictionary = {}) -> void:
	world = world_ref
	stable_id = object_id
	kind = object_kind
	display_name = label
	data = extra
	collision_layer = 2
	collision_mask = 0
	monitoring = true

func get_prompt() -> String:
	match kind:
		"pickup":
			return "E  —  pick up %s" % display_name
		"document":
			return "E  —  read %s" % display_name
		"fragment":
			return "E  —  collect %s" % display_name
		"clue":
			return "E  —  inspect %s" % display_name
		"switch":
			return "E  —  activate %s" % display_name
		"valve":
			return "E  —  turn %s" % display_name
		"keypad":
			return "E  —  use %s" % display_name
		"sequence":
			return "E  —  operate %s" % display_name
		"machine":
			return "E  —  access %s" % display_name
		"exit":
			return "E  —  open %s" % display_name
		_:
			return "E  —  interact"

func interact(player: Node) -> void:
	if not is_inside_tree() or world == null:
		return
	interacted.emit(self, player)
	if world.has_method("_on_interactable_used"):
		world._on_interactable_used(self, player)

func mark_collected() -> void:
	visible = false
	collision_layer = 0
	monitoring = false
