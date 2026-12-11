extends SceneTree

const C = preload("res://seal_catalog.gd")
const M = preload("res://cultivation.gd")
const Craft = preload("res://crafting.gd")
const Save = preload("res://logistics_save.gd")
const Roles = preload("res://role_slots.gd")

func _initialize() -> void:
	var out := Save.new("res://demo/unused.cfg",C.ITEMS.size())
	var state := out.data.duplicate(true)
	state.manuals = {}
	state.manual_paths = {}
	state.manual = ""
	for book in M.ALL_IDS:
		state.manuals[book] = M.MAX_XP
		state.manual_paths[book] = ["","",""]
	for element in C.ELEMENTS:
		state.shards[element] = 999
	for family in range(3,C.ITEMS.size()):
		for rank in range(1,10):
			for branch in C.width_at(rank):
				var item := C.node_item(family,rank,branch)
				item.uid = "showcase-%d-%d-%d"%[family,rank,branch]
				state.vault.append(item)
				if branch==0:state.known.append_array(Craft.recipe_keys(family,rank))
	state.plan = ["showcase-6-9-1","showcase-6-9-0","showcase-8-4-0","showcase-18-9-0","showcase-20-3-0"]
	out.data = state
	if not out.valid(state):
		quit(1)
		return
	var config := ConfigFile.new()
	config.set_value("logistics","state",state)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://demo"))
	var result := config.save(Roles.TEMPLATE)
	print("Showcase: ",state.vault.size()," seals, ",state.known.size()," recipes, ",state.manuals.size()," manuals")
	quit(0 if result==OK else 1)
