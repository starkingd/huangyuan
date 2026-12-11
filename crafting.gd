extends RefCounted

const MAX_RANK := 9
const LEGEND_WEAR_CHANCE := 0.35
const BREAK_CHANCE := 0.15
const Catalog = preload("res://seal_catalog.gd")
const CATALYSTS := [
	[4, 5, 3], [5, 3, 4], [3, 5, 4], [4, 3, 5],
	[5, 4, 3], [4, 5, 3], [3, 5, 4], [5, 3, 4],
]
const CATALYST_RANKS := [1, 1, 1, 2, 1, 2, 3, 2]
const FORK_RANK := 5
const EARLY_RANK := 3
const SHARD_COST := 3
const SISTER := [9, 18, 7, 4, 21, 15, 3, 19, 13, 10, 16, 20, 17, 13, 8, 4, 10, 14, 7, 3, 5, 11]
const EARLY := [22, 6, 23, 9, 5, 17, 6, 12, 24, 19, 11, 13, 8, 14, 15, 6, 21, 16, 19, 4, 8, 13]

static func sister(id: int) -> int:
	return SISTER[id - 3] if id - 3 < SISTER.size() else peers(id)[0]

static func peers(id: int) -> Array[int]:
	var ids: Array[int] = []
	for other in range(3, Catalog.ITEMS.size()):
		if other != id and Catalog.ITEMS[other].tag == Catalog.ITEMS[id].tag:
			ids.append(other)
	return ids

static func recipe_keys(id: int, rank: int, node := 0) -> Array:
	if rank < 1 or rank >= MAX_RANK:
		return []
	var keys := []
	for choice in 3:
		keys.append(key_for(id,rank) + ("@0.%d" % choice if choice else ""))
	return keys

static func old_keys(id: int, rank: int) -> Array:
	var key := key_for(id, rank)
	return [key, key + (":fork" if rank == FORK_RANK else (":early" if rank == EARLY_RANK else ":b")), key + ":c"]

static func rank_of(item: Dictionary) -> int:
	return item.get("rank", 1)

static func legendary(item: Dictionary) -> bool:
	return rank_of(item) >= Catalog.LEGEND_RANK

static func add_salvage_yield(totals: Dictionary, item: Dictionary) -> int:
	if legendary(item):
		return 0
	var elements: Array = Catalog.describe(item).elements
	var amount := rank_of(item)
	for i in amount:
		var tag: String = elements[i%elements.size()]
		totals[tag] = totals.get(tag,0)+1
	return amount

static func wear_limit(item: Dictionary) -> int:
	return rank_of(item) - 3 if legendary(item) else 0

static func legend_claim(held: Dictionary, defeated: Dictionary) -> String:
	if not legendary(held) or not legendary(defeated) or held.id != defeated.id or rank_of(held) != rank_of(defeated) or held.get("node",0) != defeated.get("node",0) or held.get("root",held.id) != defeated.get("root",defeated.id):
		return ""
	if held.get("wear", 0) > 0:
		return "repair"
	if defeated.get("wear", 0) == wear_limit(defeated) - 1:
		return "loot"
	return ""

static func key_for(id: int, rank: int) -> String:
	return "%d:%d" % [id, rank]

static func recipe(key: String) -> Dictionary:
	var prefix := key.get_slice("@",0)
	var root := int(prefix.get_slice(":",0))
	var rank := int(prefix.get_slice(":",1))
	var suffix := key.get_slice("@",1) if "@" in key else "0.0"
	var node := int(suffix.get_slice(".",0))
	var choice := int(suffix.get_slice(".",1))
	if root < 3 or root >= Catalog.ITEMS.size() or node < 0 or node >= Catalog.width_at(rank) or key not in recipe_keys(root,rank,node):
		return {}
	var parent := Catalog.node_item(root,rank,node)
	var child := Catalog.node_item(root,rank+1,choice)
	var rule := old_rule(key_for(parent.id,rank))
	rule.root = root
	rule.node = node
	rule.result_id = child.id
	rule.child = child
	if choice > 0:
		var catalyst: int = peers(parent.id)[choice-1]
		rule.ingredients = [{"id":catalyst,"rank":rank}, {"id":parent.id,"rank":1}]
	if rank in [1,2] and Catalog.FUSION_CATALYST.has(rule.result_id):
		var id: int = Catalog.FUSION_CATALYST[rule.result_id]
		if not rule.ingredients.any(func(i): return Catalog.ITEMS[i.id].tag == Catalog.ITEMS[id].tag):
			rule.ingredients.append({"id":id,"rank":1})
	return rule

static func page_title(key: String, short_form := false) -> String:
	var rule := recipe(key)
	if rule.is_empty():
		return ""
	var child: Dictionary = rule.child
	var spec := Catalog.describe(child)
	if short_form:
		return "%d转%s"%[child.rank,spec.name]
	var path := branch_path(child)
	return "%s谱 · %s · %d转 %s%s"%[Catalog.ITEMS[rule.root].name,spec.element_name,child.rank,spec.name," · 支线 "+path if path!="" else ""]

static func branch_path(child: Dictionary) -> String:
	return str(Catalog.ITEMS[child.id].name) if child.rank>1 else ""

static func migrate_page(key:String) -> String:
	var base:=key.get_slice("@",0)
	var rank:=base.get_slice(":",1).to_int()
	var root:=base.get_slice(":",0).to_int()
	if root<3 or root>=Catalog.ITEMS.size() or rank<1 or rank>8:return key
	if base.count(":")>1:
		var old:=old_rule(key)
		return key if old.is_empty() else key_for(old.result_id,rank)
	var suffix:=key.get_slice("@",1)
	var node:=suffix.get_slice(".",0).to_int()
	var choice:=suffix.get_slice(".",1).to_int()
	var forks:=rank in [2,5,8]
	var width:=27 if rank==8 else (9 if rank>=5 else (3 if rank>=2 else 1))
	var dest:=floori(float(node*3+choice if forks else node)/maxi(1,int(width/3)))
	return str(recipe_keys(root,rank)[dest]) if dest in range(3) else key

static func old_rule(key: String) -> Dictionary:
	var parts := key.split(":")
	if parts.size() not in [2, 3] or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return {}
	var id := int(parts[0])
	var rank := int(parts[1])
	if id < 3 or id >= Catalog.ITEMS.size() or rank < 1 or rank >= MAX_RANK or key not in old_keys(id, rank):
		return {}
	if parts.size() == 3:
		var alternatives := peers(id)
		var first := sister(id) if rank == FORK_RANK else alternatives[0]
		if rank == EARLY_RANK and id - 3 < EARLY.size():
			first = EARLY[id - 3]
		var dest := first
		if parts[2] == "c":
			dest = alternatives[1] if alternatives[0] == first else alternatives[0]
		return {"id":id, "rank":rank, "result_id":dest, "ingredients":[{"id":dest, "rank":maxi(1, rank - 1)}, {"id":id, "rank":maxi(1, floori(rank / 2.0))}]}
	# Preserve all previously discoverable recipes when adding new families.
	var material_count := 19 if id < 22 else (36 if id<39 else 37)
	var material: int = CATALYSTS[rank - 1][id - 3] if id < 6 else 3 + posmod(id * 5 + rank * 7 + rank * rank, material_count)
	var ingredients := [{"id": material, "rank": CATALYST_RANKS[rank - 1]}]
	if rank >= 3 and (rank + id) % 4 != 0:
		ingredients.append({"id": 3 + posmod(material + rank + id * 3, material_count), "rank": 1 if rank < 6 else 2})
	if rank >= 6 and (rank + id) % 3 != 0:
		ingredients.append({"id": 3 + posmod(material * 2 + id + rank, material_count), "rank": 1})
	return {"id": id, "rank": rank, "result_id": id, "ingredients": ingredients}

static func success_rate(rank: int) -> float:
	return 0.90 - (rank - 1) * 0.075

static func matches(rule: Dictionary, materials: Array) -> bool:
	if rule.is_empty() or rule.ingredients.size() != materials.size():
		return false
	var expected := []
	for ingredient in rule.ingredients:
		expected.append(key_for(ingredient.id, ingredient.rank))
	for item in materials:
		var key := key_for(item.id, rank_of(item))
		if not expected.has(key):
			return false
		expected.erase(key)
	return expected.is_empty()
