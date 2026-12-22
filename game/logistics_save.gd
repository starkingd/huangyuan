extends RefCounted

const Craft = preload("res://crafting.gd")
const Cultivation = preload("res://cultivation.gd")
const Catalog = preload("res://seal_catalog.gd")
const PASSIVE_PLAN := 4
const PRESET_COUNT := 3
const HIT_LIMIT := 5
const RISK_SLOTS := [0, 1, 2, PASSIVE_PLAN]
var path: String
var catalog_size: int
var error := OK
var craft_rng := RandomNumberGenerator.new()
var refs_source := {}
var refs_by_uid := {}
var materials_source := {}
var materials_by_form := {}
var ready_source := {}
var ready_list := []
var data := {"route_version":2,"vault": [], "plan": ["", "", "", "", ""], "last": {}, "pending": {}, "known": [], "shards": {}}
var salvage_receipt := {}
var showcase_stock:Array=[]
var showcase_pages:Array=[]
var cloud=null
const MAX_TOY_BYTES:=8*1024*1024

func open_toy(bridge) -> Error:
	if error!=OK:return error
	# Restore before initializing an empty vault or settling an interrupted raid.
	# Use binary variants so IDs, ratios and typed arrays survive the round trip.
	if bridge!=null and bridge.snapshot!="":
		var packed:=Marshalls.base64_to_raw(bridge.snapshot)
		if packed.is_empty():return ERR_FILE_CORRUPT
		var decoded:=packed.decompress_dynamic(MAX_TOY_BYTES,FileAccess.COMPRESSION_DEFLATE)
		if decoded.is_empty():return ERR_FILE_CORRUPT
		var restored:Variant=bytes_to_var(decoded)
		if not valid(restored):return ERR_FILE_CORRUPT
		if restored!=data or not FileAccess.file_exists(path):
			var result:=commit(restored)
			if result!=OK:return result
	elif not FileAccess.file_exists(path):
		var result:=commit(data.duplicate(true))
		if result!=OK:return result
	cloud=bridge
	if cloud!=null:cloud.ready()
	return OK

func _init(save_path: String, item_count: int) -> void:
	path = save_path
	catalog_size = item_count
	if not FileAccess.file_exists(path):
		return
	var config := ConfigFile.new()
	error = config.load(path)
	if error != OK:
		return
	var saved: Variant = config.get_value("logistics", "state", null)
	if saved is Dictionary and saved.get("route_version",1)<2:
		for items in [saved.get("vault",[]),saved.get("pending",{}).get("carried",[]),saved.get("last",{}).get("fresh",[]),saved.get("last",{}).get("lost",[]),saved.get("last",{}).get("returned",[]),saved.get("last",{}).get("worn",[])]:
			for item in items:
				if item is Dictionary and item.has("node"):
					var rank:int=item.get("rank",1)
					item.node=int(item.node/(9 if rank>=9 else (3 if rank>=6 else 1)))
		for owner in [saved, saved.get("last", {})]:
			for field in (["known"] if is_same(owner,saved) else ["recipes","lost_recipes"]):
				if not owner is Dictionary or not owner.get(field) is Array:continue
				var migrated := []
				for key in owner[field]:
					var mapped = Craft.migrate_page(key) if key is String else key
					if not migrated.has(mapped):
						migrated.append(mapped)
				owner[field] = migrated
		saved.route_version=2
	if saved is Dictionary and saved.get("plan") is Array and saved.plan.size() == 4:
		saved.plan.append("")
		if saved.get("pending") is Dictionary and saved.pending.get("plan") is Array and saved.pending.plan.size() == 4:
			saved.pending.plan.append("")
	if not valid(saved):
		error = ERR_FILE_CORRUPT
		return
	data = saved
	if not data.has("shards"):
		data.shards = {}
	# Drop retired rolls from every item collection, including interrupted raids.
	for items in [data.vault, data.pending.get("carried", []), data.last.get("returned", []), data.last.get("lost", []), data.last.get("fresh", []), data.last.get("worn", [])]:
		for item in items:
			item.erase("power")
	if not data.has("known"):
		data.known = []

func valid(saved: Variant) -> bool:
	if not saved is Dictionary:
		return false
	if not Cultivation.valid_state(saved.get("manuals",{}),saved.get("manual",""),saved.get("manual_paths",{}),saved.get("manual_stats",{})):
		return false
	if not saved.get("vault") is Array or not saved.get("plan") is Array or saved.plan.size() != 5:
		return false
	if not saved.get("last") is Dictionary or not saved.get("pending") is Dictionary:
		return false
	if not valid_recipes(saved.get("known", [])):
		return false
	var presets: Variant = saved.get("presets",[[],[],[]])
	if not presets is Array or presets.size()!=PRESET_COUNT:
		return false
	for preset in presets:
		if not preset is Array or (not preset.is_empty() and preset.size()!=5):
			return false
		var used := {}
		for slot in preset:
			if not slot is Dictionary or not slot.get("uid") is String or not slot.get("label") is String:
				return false
			if slot.uid!="":
				if used.has(slot.uid):
					return false
				used[slot.uid] = true
	if not saved.get("normal_cast",false) is bool or not valid_shards(saved.get("shards", {})) or not valid_shards(saved.last.get("shards", {})):
		return false
	var known := {}
	for item in saved.vault:
		if not valid_item(item) or known.has(item.uid):
			return false
		if item.uid == saved.plan[PASSIVE_PLAN] and Catalog.ITEMS[item.id].type != "passive":
			return false
		known[item.uid] = true
	for uid in saved.plan:
		if not uid is String:
			return false
		if not uid.is_empty() and not known.erase(uid):
			return false
	if not saved.pending.is_empty():
		if not saved.pending.get("carried") is Array or not saved.pending.get("plan") is Array or saved.pending.plan.size() != 5:
			return false
		if saved.plan != ["", "", "", saved.pending.plan[3], ""]:
			return false
		var reserved := {}
		for item in saved.pending.carried:
			if not valid_item(item) or reserved.has(item.uid) or not RISK_SLOTS.has(saved.pending.plan.find(item.uid)):
				return false
			if item.uid == saved.pending.plan[PASSIVE_PLAN] and Catalog.ITEMS[item.id].type != "passive":
				return false
			reserved[item.uid] = true
		for i in RISK_SLOTS:
			var uid: Variant = saved.pending.plan[i]
			if not uid is String or (not uid.is_empty() and not reserved.erase(uid)):
				return false
	if not saved.last.is_empty():
		if not saved.last.get("outcome") is String or not saved.last.get("kills") is int or not saved.last.get("seconds") is int:
			return false
		for key in ["fresh", "returned", "lost"]:
			if not saved.last.get(key) is Array:
				return false
			for item in saved.last[key]:
				if not valid_item(item):
					return false
		if not valid_recipes(saved.last.get("recipes", [])) or not valid_recipes(saved.last.get("lost_recipes", [])):
			return false
		if not valid_hits(saved.last.get("hits",[])):
			return false
		if not saved.last.get("worn", []) is Array:
			return false
		for item in saved.last.get("worn", []):
			if not valid_item(item):
				return false
	return true

func valid_hits(hits: Variant) -> bool:
	if not hits is Array or hits.size()>HIT_LIMIT:
		return false
	for hit in hits:
		if not hit is Dictionary or not hit.get("source") is String or hit.source.is_empty() or not hit.get("at") is int or hit.at<0 or not hit.get("lethal") is bool:
			return false
		var amounts:=["guard","stone","blood","lost"]
		if hit.has("light"):amounts.append("light")
		for key in amounts:
			var value: Variant = hit.get(key)
			if (not value is float and not value is int) or not is_finite(float(value)) or value<0:
				return false
	return true

func valid_shards(shards: Variant) -> bool:
	if not shards is Dictionary:
		return false
	for tag in shards:
		if tag not in Catalog.ELEMENTS or not shards[tag] is int or shards[tag] < 0:
			return false
	return true

func valid_item(item: Variant) -> bool:
	return item is Dictionary and item.get("uid") is String and not item.uid.is_empty() \
			and item.get("id") is int and item.id >= 3 and item.id < catalog_size \
			and item.get("rank", 1) is int and Craft.rank_of(item) >= 1 and Craft.rank_of(item) <= Craft.MAX_RANK \
			and item.get("root",item.id) is int and item.get("root",item.id) >= 3 and item.get("root",item.id) < catalog_size \
			and item.get("node",0) is int and item.get("node",0) >= 0 and item.get("node",0) < Catalog.width_at(Craft.rank_of(item)) \
			and Catalog.node_item(item.get("root",item.id),Craft.rank_of(item),item.get("node",0)).id == item.id \
			and item.get("wear", 0) is int and item.get("wear", 0) >= 0 and item.get("wear", 0) <= Craft.wear_limit(item)

func valid_recipes(recipes: Variant) -> bool:
	if not recipes is Array:
		return false
	var seen := {}
	for key in recipes:
		if not key is String or Craft.recipe(key).is_empty() or seen.has(key):
			return false
		seen[key] = true
	return true

func refill_showcase(next:Dictionary)->bool:
	if showcase_stock.is_empty() or not next.pending.is_empty():return false
	var forms:={}
	var ids:={}
	var changed:=false
	for i in next.vault.size():
		var s:Dictionary=next.vault[i]
		ids[s.uid]=true
		forms[Vector3i(s.get("root",s.id),s.get("rank",1),s.get("node",0))]=true
		if s.get("wear",0)>0:
			# The settlement report may still refer to the original damaged item.
			next.vault[i]=s.merged({"wear":0},true)
			changed=true
	for s in showcase_stock:
		var form:=Vector3i(s.root,s.rank,s.node)
		if forms.has(form):continue
		var restored:Dictionary=s.duplicate()
		# A crafted upgrade keeps its original UID; never overwrite that player's item.
		if ids.has(restored.uid):restored.uid=Crypto.new().generate_random_bytes(16).hex_encode()
		next.vault.append(restored)
		ids[restored.uid]=true
		forms[form]=true
		changed=true
	var pages:={}
	for key in next.known:pages[key]=true
	for key in showcase_pages:
		if not pages.has(key):
			next.known.append(key)
			changed=true
	return changed

func commit(next: Dictionary) -> Error:
	if error != OK:
		return error
	if not valid(next):
		return ERR_INVALID_DATA
	refill_showcase(next)
	var config := ConfigFile.new()
	config.set_value("logistics", "state", next)
	var temp_path := path + ".tmp"
	var result := config.save(temp_path)
	if result == OK:
		result = DirAccess.rename_absolute(temp_path, path)
	if result == OK:
		var raid_boundary:bool=data.pending.is_empty()!=next.pending.is_empty()
		data = next
		salvage_receipt = {}
		if cloud!=null:
			var raw:=var_to_bytes(data)
			if raw.size()<=MAX_TOY_BYTES:
				cloud.save(Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE)),raid_boundary)
			else:
				cloud.oversize()
	return result

func find_item(uid: String) -> Dictionary:
	if uid == "":
		return {}
	for item in data.vault:
		if item.uid == uid:
			return item
	return {}

func dismantle(uid: String) -> String:
	return dismantle_many([uid])

func dismantle_many(uids: Array) -> String:
	if uids.is_empty() or not data.pending.is_empty():
		return "仅可分解在库刻印"
	var seen := {}
	for uid in uids:
		if seen.has(uid) or data.plan.has(uid):
			return "只能分解未装备的非传奇刻印"
		seen[uid] = true
	var totals := {}
	var count := 0
	for item in data.vault:
		if not seen.has(item.uid):
			continue
		if Craft.legendary(item):
			return "只能分解未装备的非传奇刻印"
		Craft.add_salvage_yield(totals,item)
		count += 1
	if count!=seen.size():
		return "刻印已不在仓库"
	var next := data.duplicate(true)
	for tag in totals:
		next.shards[tag] = next.shards.get(tag,0)+totals[tag]
	next.vault = next.vault.filter(func(entry): return not seen.has(entry.uid))
	var before := data
	if commit(next)!=OK:
		return "保存失败，刻印未消耗"
	salvage_receipt = {"before":before,"totals":totals,"count":count}
	return ""

func undo_salvage() -> String:
	if salvage_receipt.is_empty():
		return "没有可撤销的分解"
	return "" if commit(salvage_receipt.before)==OK else "保存失败，仍可重试撤销"

func forge_shards(id: int, count := 1) -> String:
	if not data.pending.is_empty() or id < 3 or id >= catalog_size or count < 1:
		return "无效的重铸目标"
	var tag: String = Catalog.ITEMS[id].tag
	if count > int(data.shards.get(tag, 0) / Craft.SHARD_COST):
		return "%s碎片不足" % tag
	var next := data.duplicate(true)
	next.shards[tag] -= Craft.SHARD_COST * count
	var crypto := Crypto.new()
	for i in count:
		next.vault.append({"id":id, "rank":1, "uid":crypto.generate_random_bytes(16).hex_encode()})
	return "" if commit(next) == OK else "保存失败，碎片未消耗"

func preset_references() -> Dictionary:
	if not is_same(refs_source,data):
		refs_source = data
		refs_by_uid = {}
		var presets: Array = data.get("presets",[])
		for i in presets.size():
			for slot in presets[i].size():
				var uid: String = presets[i][slot].uid
				if uid!="":
					if not refs_by_uid.has(uid):
						refs_by_uid[uid] = []
					refs_by_uid[uid].append(Vector2i(i,slot))
	return refs_by_uid

func recipe_supplies(key: String) -> Array:
	if not data.known.has(key) or not data.pending.is_empty():
		return []
	return match_supplies(Craft.recipe(key))

func match_supplies(rule: Dictionary) -> Array:
	if not is_same(materials_source,data):
		materials_source = data
		materials_by_form = {}
		for item in data.vault:
			var form := Vector2i(item.id,Craft.rank_of(item))
			if not materials_by_form.has(form):
				materials_by_form[form] = []
			materials_by_form[form].append(item)
	var reserved := {}
	var refs := preset_references()
	var rows := []
	for needed in [rule] + rule.ingredients:
		var uid := ""
		var equipped := ""
		var referenced := ""
		var candidates:Array=materials_by_form.get(Vector2i(needed.id,needed.rank),[])
		if needed.has("root"):
			candidates=candidates.duplicate()
			for sibling in Craft.peers(needed.root):
				candidates.append_array(materials_by_form.get(Vector2i(sibling,needed.rank),[]))
		for item in candidates:
			if needed.has("root") and item.get("root",item.id)!=needed.root:
				continue
			if reserved.has(item.uid):
				continue
			if data.plan.has(item.uid):
				if equipped.is_empty():
					equipped = item.uid
				continue
			if refs.has(item.uid):
				if referenced=="":
					referenced = item.uid
				continue
			uid = item.uid
			break
		if uid=="":
			uid = referenced
		var status := "ready" if uid != "" else ("equipped" if equipped != "" else "missing")
		if uid == "":
			uid = equipped
		if uid != "":
			reserved[uid] = true
		rows.append({"need":needed,"uid":uid,"state":status,"refs":refs.get(uid,[])})
	return rows

func craftable_recipes() -> Array:
	if is_same(ready_source,data):
		return ready_list
	ready_source = data
	ready_list = []
	if data.known.is_empty() or not data.pending.is_empty():
		return ready_list
	var parents := {}
	for item in data.vault:
		if not data.plan.has(item.uid) and Craft.rank_of(item)<Craft.MAX_RANK:
			parents[Vector3i(item.get("root",item.id),Craft.rank_of(item),item.get("node",0))] = true
	var possible := {}
	for p in parents:
		for key in Craft.recipe_keys(p.x,p.y,p.z):
			possible[key] = true
	for key in data.known:
		if possible.has(key):
			var rule := Craft.recipe(key)
			var supplies := match_supplies(rule)
			if supplies.all(func(row): return row.state=="ready"):
				ready_list.append({"key":key,"root":rule.root,"item":rule.child,"linked":supplies.any(func(row): return not row.refs.is_empty())})
	ready_list.sort_custom(func(a,b):
		if a.linked!=b.linked: return not a.linked
		if a.item.rank!=b.item.rank: return a.item.rank<b.item.rank
		if a.root!=b.root: return a.root<b.root
		return a.item.node<b.item.node)
	return ready_list

func recipe_loadout(key: String) -> Array:
	var picked := []
	for row in recipe_supplies(key):
		if row.state != "ready":
			return []
		picked.append(row.uid)
	return picked

func slot_change(index: int, uid: String) -> Dictionary:
	if index < 0 or index >= data.plan.size() or not data.pending.is_empty():
		return {"error":ERR_INVALID_PARAMETER,"reason":"当前不能更改出战配置"}
	var item := find_item(uid)
	if not uid.is_empty() and item.is_empty():
		return {"error":ERR_DOES_NOT_EXIST,"reason":"刻印已不在仓库"}
	if index == PASSIVE_PLAN and not item.is_empty() and Catalog.ITEMS[item.id].type != "passive":
		return {"error":ERR_INVALID_PARAMETER,"reason":"被动槽只能放被动刻印"}
	var plan: Array = data.plan.duplicate()
	if not uid.is_empty():
		var assigned: int = plan.find(uid)
		if assigned >= 0:
			plan[assigned] = ""
	plan[index] = uid
	return {"error":OK,"plan":plan}

func set_slot(index: int, uid: String) -> Error:
	var change := slot_change(index,uid)
	if change.error != OK:
		return change.error
	var next := data.duplicate(true)
	next.plan = change.plan
	return commit(next)


func save_preset(index: int) -> Error:
	if index<0 or index>=PRESET_COUNT or not data.pending.is_empty():
		return ERR_INVALID_PARAMETER
	var slots := []
	for uid in data.plan:
		var item := find_item(uid)
		var title := "" if item.is_empty() else "%s %d转"%[Catalog.describe(item).name,Craft.rank_of(item)]
		slots.append({"uid":uid,"label":title})
	var next := data.duplicate(true)
	if not next.has("presets"):
		next.presets = [[],[],[]]
	next.presets[index] = slots
	return commit(next)

func preset_review(index: int) -> Dictionary:
	if index<0 or index>=PRESET_COUNT:
		return {}
	var slots: Array = data.get("presets",[[],[],[]])[index]
	if slots.is_empty():
		return {}
	var plan := []
	var missing := []
	var reason := ""
	for slot in slots:
		var item := find_item(slot.uid)
		if slot.uid!="" and item.is_empty():
			missing.append(plan.size())
		elif plan.size()==PASSIVE_PLAN and not item.is_empty() and Catalog.ITEMS[item.id].type!="passive":
			reason = "被动槽刻印不适用"
		plan.append(slot.uid)
	if not missing.is_empty():
		reason = "方案中的 %d 枚刻印已不在仓库"%missing.size()
	return {"plan":plan,"slots":slots,"missing":missing,"reason":reason}

func apply_preset(index: int) -> Error:
	if not data.pending.is_empty():
		return ERR_ALREADY_IN_USE
	var review := preset_review(index)
	if review.is_empty() or review.reason!="":
		return ERR_INVALID_DATA
	var next := data.duplicate(true)
	next.plan = review.plan
	return commit(next)

func deploy() -> Error:
	if not data.pending.is_empty():
		return ERR_ALREADY_IN_USE
	var next := data.duplicate(true)
	var carried := []
	var plan: Array = next.plan.duplicate()
	for i in RISK_SLOTS:
		var item := find_item(plan[i])
		if not item.is_empty():
			carried.append(item)
			next.vault = next.vault.filter(func(stored): return stored.uid != item.uid)
		next.plan[i] = ""
	next.pending = {"carried": carried, "plan": plan}
	return commit(next)

func is_carried(uid: String) -> bool:
	return not data.pending.is_empty() and data.pending.carried.any(func(item): return item.uid == uid)

func repair_legend(uid: String) -> Error:
	if data.pending.is_empty():
		return ERR_DOES_NOT_EXIST
	var next := data.duplicate(true)
	var items: Array = next.pending.carried
	if next.plan[3] == uid:
		items = next.vault
	for item in items:
		if item.uid == uid and Craft.legendary(item) and item.get("wear", 0) > 0:
			item.wear -= 1
			return commit(next)
	return ERR_DOES_NOT_EXIST

func manual_choices(key: String) -> Array:
	return data.get("manual_paths",{}).get(key,[])

func manual_stats(key: String) -> Array:
	return data.get("manual_stats",{}).get(key,Cultivation.EMPTY_STATS).duplicate()

func free_points(key: String) -> int:
	if not data.get("manuals",{}).has(key):
		return 0
	var left := Cultivation.level(data.manuals[key],manual_choices(key))*Cultivation.POINTS_PER_RANK
	for value in manual_stats(key):
		left -= value
	return left

func assign_points(key: String, additions: Array) -> Error:
	if not data.pending.is_empty() or not data.get("manuals",{}).has(key) or not Cultivation.valid_allocation(additions,free_points(key)) or additions==Cultivation.EMPTY_STATS:
		return ERR_INVALID_PARAMETER
	var next := data.duplicate(true)
	var values := manual_stats(key)
	for i in values.size():
		values[i] += additions[i]
	if not next.has("manual_stats"):
		next.manual_stats = {}
	next.manual_stats[key] = values
	return commit(next)

func restart_manual(key: String) -> Error:
	if not data.pending.is_empty() or not data.get("manuals",{}).has(key):
		return ERR_INVALID_PARAMETER
	var next := data.duplicate(true)
	next.manuals[key] = 0
	next.get("manual_paths",{}).erase(key)
	next.get("manual_stats",{}).erase(key)
	return commit(next)

func manual_gate(key: String, held: Array = []) -> Dictionary:
	if not data.get("manuals",{}).has(key):
		return {}
	var picks := manual_choices(key)
	var pending := picks.find("")
	if pending>=0:
		return {"deferred":true,"rank":Cultivation.GATES[pending],"choices":Cultivation.offered(key,pending)}
	if picks.size()>=3:
		return {}
	var rank: int = Cultivation.GATES[picks.size()]
	var tag: String = Cultivation.BOOKS[key].tags[0]
	var roots := []
	for id in range(3,Catalog.ITEMS.size()):
		if Catalog.ITEMS[id].tag==tag:
			roots.append(id)
	var root: int = roots[picks.size()%roots.size()]
	var form := Catalog.node_item(root,1+2*picks.size(),0)
	var candidates := []
	var refs := preset_references()
	for item in data.vault:
		if item.id!=form.id or Craft.rank_of(item)!=form.rank or item.get("root",item.id)!=root or item.get("node",0)!=0:
			continue
		if not data.plan.has(item.uid) and not refs.has(item.uid) and not held.has(item.uid):
			candidates.append(item.uid)
	return {"rank":rank,"tag":tag,"form":form,"count":Cultivation.COSTS[picks.size()],"xp":Cultivation.threshold(rank),
		"candidates":candidates,"choices":Cultivation.offered(key,picks.size())}

func promote_manual(key: String, rank: int, uid: String, choice: String, held: Array = []) -> String:
	if not data.pending.is_empty():
		return "战局中不能进阶"
	var gate := manual_gate(key,held)
	if gate.is_empty() or gate.rank!=rank or not gate.choices.has(choice):
		return "进阶条件已变化"
	var next := data.duplicate(true)
	if not next.has("manual_paths"):
		next.manual_paths = {}
	var picks := manual_choices(key).duplicate()
	if gate.get("deferred",false):
		picks[picks.find("")] = choice
	else:
		if data.manuals[key]<gate.xp:
			return "功法经验不足"
		if data.shards.get(gate.tag,0)<gate.count or not gate.candidates.has(uid):
			return "材料不足或刻印已被占用"
		next.shards[gate.tag] -= gate.count
		next.vault = next.vault.filter(func(item): return item.uid!=uid)
		picks.append(choice)
	next.manual_paths[key] = picks
	return "" if commit(next)==OK else "保存失败，材料未消耗"

func equip_manual(key: String) -> Error:
	if not data.pending.is_empty() or (key!="" and not data.get("manuals",{}).has(key)):
		return ERR_INVALID_PARAMETER
	var next := data.duplicate(true)
	next.manual = key
	return commit(next)

func settle(outcome: String, items: Array, kills: int, seconds: int, notes: Array = [], raid_shards: Dictionary = {}, hits: Array = [], scrolls: Array = []) -> Error:
	if data.pending.is_empty():
		return ERR_DOES_NOT_EXIST
	if not valid_shards(raid_shards):
		return ERR_INVALID_DATA
	for key in scrolls:
		if not Cultivation.BOOKS.has(key):
			return ERR_INVALID_DATA
	return commit(settlement_state(outcome,items,kills,seconds,notes,raid_shards,hits,scrolls))

func settlement_state(outcome: String, items: Array, kills: int, seconds: int, notes: Array, raid_shards: Dictionary, hits: Array, scrolls: Array = []) -> Dictionary:
	var next := data.duplicate(true)
	var report := {"outcome": outcome, "kills": kills, "seconds": seconds, "fresh": [], "returned": [], "lost": [], "recipes": [], "worn": []}
	report.shards = raid_shards.duplicate()
	report.hits = hits.duplicate(true)
	report.lost_recipes = []
	report.scrolls = scrolls.duplicate()
	report.training = 0
	if outcome=="escaped":
		var progress := Cultivation.study(next.get("manuals",{}),next.get("manual",""),scrolls,kills)
		next.manuals = progress.books
		report.training = progress.training
	for note in notes:
		if next.known.has(note):
			continue
		if outcome=="escaped":
			next.known.append(note)
			report.recipes.append(note)
		elif not report.lost_recipes.has(note):
			report.lost_recipes.append(note)
	if outcome == "escaped":
		for tag in raid_shards:
			next.shards[tag] = next.shards.get(tag,0) + raid_shards[tag]
		var carried: Array = data.pending.carried
		for item in items:
			next.vault.append(item)
			if carried.any(func(prior): return prior.uid == item.uid):
				report.returned.append(item)
			else:
				report.fresh.append(item)
		for i in RISK_SLOTS:
			var uid: String = data.pending.plan[i]
			if items.any(func(item): return item.uid == uid):
				next.plan[i] = uid
	else:
		for item in items:
			if Craft.legendary(item):
				record_legend_damage(next, report, item)
			else:
				report.lost.append(item)
		var protected := find_item(data.plan[3])
		if Craft.legendary(protected):
			record_legend_damage(next, report, protected)
	for item in data.pending.carried:
		if items.any(func(entry): return entry.uid == item.uid):
			continue
		if outcome != "escaped" and Craft.legendary(item):
			record_legend_damage(next, report, item)
		else:
			report.lost.append(item)
	next.last = report
	next.pending = {}
	return next

func record_legend_damage(next: Dictionary, report: Dictionary, item: Dictionary) -> void:
	var worn := item.duplicate()
	worn.wear = item.get("wear", 0) + 1
	next.vault = next.vault.filter(func(entry): return entry.uid != item.uid)
	if worn.wear < Craft.wear_limit(worn):
		next.vault.append(worn)
		report.worn.append(worn)
	else:
		report.lost.append(worn)
		if next.plan[3] == item.uid:
			next.plan[3] = ""

func craft_error(main_uid: String, catalyst_uids: Array) -> String:
	if not data.pending.is_empty() or catalyst_uids.is_empty() or catalyst_uids.size() > 3:
		return "请选择主刻印和一至三枚辅材"
	var main := find_item(main_uid)
	if main.is_empty():
		return "请选择有效的主刻印"
	var ids := [main_uid]
	for uid in catalyst_uids:
		var item := find_item(uid)
		if item.is_empty() or ids.has(uid):
			return "每个材料槽需要一枚独立刻印"
		ids.append(uid)
	if ids.any(func(uid): return data.plan.has(uid)):
		return "请先卸下出战配置中的材料"
	if Craft.rank_of(main) == Craft.MAX_RANK:
		return "主刻印已达九转"
	return ""

func craft(main_uid: String, catalyst_uids: Array) -> String:
	var problem := craft_error(main_uid,catalyst_uids)
	if problem != "":
		return problem
	var main := find_item(main_uid)
	var ids := [main_uid]+catalyst_uids
	var materials := catalyst_uids.map(func(uid): return find_item(uid))
	var rank := Craft.rank_of(main)
	var key := ""
	var rule := {}
	for candidate in Craft.recipe_keys(main.get("root",main.id), rank, main.get("node",0)):
		rule = Craft.recipe(candidate)
		if Craft.matches(rule, materials):
			key = candidate
			break
	var correct := not key.is_empty()
	var rng_before := craft_rng.state
	var next := data.duplicate(true)
	if correct and craft_rng.randf() < Craft.success_rate(rank):
		if not next.known.has(key):
			next.known.append(key)
		var upgraded := main.duplicate()
		upgraded.merge(rule.child, true)
		next.vault = next.vault.filter(func(item): return not ids.has(item.uid))
		next.vault.append(upgraded)
		if commit(next)==OK:
			return ""
		craft_rng.state = rng_before
		return "合成未保存，材料已保留"
	var outcomes := PackedStringArray()
	for i in ids.size():
		var uid: String = ids[i]
		var roll := craft_rng.randf()
		var result := "完好"
		var original := find_item(uid)
		if Craft.legendary(original):
			if roll < Craft.LEGEND_WEAR_CHANCE:
				var worn := original.duplicate()
				worn.wear = original.get("wear", 0) + 1
				next.vault = next.vault.filter(func(item): return item.uid != uid)
				if worn.wear < Craft.wear_limit(worn):
					next.vault.append(worn)
					result = "损伤+1"
				else:
					result = "耐久耗尽"
		elif roll < Craft.BREAK_CHANCE:
			next.vault = next.vault.filter(func(item): return item.uid != uid)
			result = "破碎"
		outcomes.append(("主材" if i == 0 else "辅材%d" % i) + result)
	if commit(next) != OK:
		craft_rng.state = rng_before
		return "合成未保存，材料已保留"
	return ("配方正确 · 合成失败" if correct else "合成失败 · 配方不匹配") + "\n" + "  /  ".join(outcomes)
