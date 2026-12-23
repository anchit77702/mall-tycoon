extends RefCounted
## Pure simulation. The player owns property and shared services, never tenant inventories.
const WIDTH := 11
const HEIGHT := 9
const ENTRANCE := Vector2i(5, 0)
const START_CASH := 16000
const BUILD_COST := {"corridor": 130, "unit": 1200}
const TENANTS := {
	"Cafe": {"rent": 270, "demand": 37, "power": 16, "color": Color("#da835b")},
	"Fashion": {"rent": 320, "demand": 35, "power": 19, "color": Color("#b78ed0")},
	"Electronics": {"rent": 390, "demand": 30, "power": 29, "color": Color("#52a9da")},
	"Books": {"rent": 220, "demand": 27, "power": 11, "color": Color("#d6b765")},
	"Groceries": {"rent": 350, "demand": 45, "power": 25, "color": Color("#71bb98")}
}
const STAFF := {
	"Cleaning": {"hire": 250, "daily": 36},
	"Security": {"hire": 280, "daily": 40},
	"Maintenance": {"hire": 320, "daily": 43},
	"Parking": {"hire": 230, "daily": 32},
	"Stock handling": {"hire": 300, "daily": 39}
}
const PARKING_COST := 650
const POWER_COST := 1200
const LEASE_FEE := 120
var tiles: Dictionary = {}
var cash: int = START_CASH
var day: int = 1
var reputation: float = 56.0
var parking: int = 1
var power: int = 1
var services: Dictionary = {}
var last_report: Dictionary = {}
var total_profit: int = 0

func reset() -> void:
	tiles.clear()
	cash = START_CASH
	day = 1
	reputation = 56.0
	parking = 1
	power = 1
	total_profit = 0
	last_report = {}
	services.clear()
	for team in STAFF:
		services[team] = 0
	# A starter lobby with two empty, independently leasable units.
	for z in range(5):
		tiles[Vector2i(5,z)] = {"kind":"corridor"}
	tiles[Vector2i(4,2)] = {"kind":"unit","tenant":""}
	tiles[Vector2i(6,2)] = {"kind":"unit","tenant":""}

func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < WIDTH and cell.y >= 0 and cell.y < HEIGHT

func neighbors(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for offset in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
		var next: Vector2i = cell + offset
		if inside(next):
			result.append(next)
	return result

func connected_paths() -> Dictionary:
	# Breadth-first tree, rooted at the front entrance. Value is predecessor.
	var parent: Dictionary = {ENTRANCE: ENTRANCE}
	var queue: Array[Vector2i] = [ENTRANCE]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for next in neighbors(cell):
			if not parent.has(next) and tiles.get(next,{}).get("kind","") == "corridor":
				parent[next] = cell
				queue.append(next)
	return parent

func accessible(cell: Vector2i, paths: Dictionary = {}) -> bool:
	var connected := paths if not paths.is_empty() else connected_paths()
	for next in neighbors(cell):
		if connected.has(next):
			return true
	return false

func path_to_unit(cell: Vector2i, paths: Dictionary = {}) -> Array[Vector2i]:
	var connected := paths if not paths.is_empty() else connected_paths()
	var result: Array[Vector2i] = []
	for next in neighbors(cell):
		if connected.has(next):
			var cursor: Vector2i = next
			result.append(cursor)
			while cursor != ENTRANCE:
				cursor = connected[cursor]
				result.append(cursor)
			result.reverse()
			return result
	return result

func build(cell: Vector2i, kind: String) -> String:
	if not inside(cell):
		return "Choose a tile inside the site."
	if tiles.has(cell):
		return "This tile is already built."
	if not BUILD_COST.has(kind):
		return "Unknown construction."
	var cost: int = BUILD_COST[kind]
	if cash < cost:
		return "Not enough funds."
	cash -= cost
	tiles[cell] = {"kind":kind}
	if kind == "unit":
		tiles[cell]["tenant"] = ""
	return "Built " + kind + "."

func demolish(cell: Vector2i) -> String:
	if cell == ENTRANCE:
		return "The entrance cannot be removed."
	if not tiles.has(cell):
		return "Nothing to remove."
	var old: Dictionary = tiles[cell]
	if old.get("tenant","") != "":
		return "End the lease before removing its unit."
	if cash < 50:
		return "Demolition costs $50."
	tiles.erase(cell)
	# Do not cut an active tenant off from the entrance.
	var paths := connected_paths()
	for location in tiles:
		if tiles[location].get("tenant","") != "" and not accessible(location, paths):
			tiles[cell] = old
			return "Cannot cut access to a leased unit."
	cash -= 50
	return "Removed tile."

func lease(cell: Vector2i, tenant: String) -> String:
	if tiles.get(cell,{}).get("kind","") != "unit":
		return "Select an empty retail unit."
	if tiles[cell].get("tenant","") != "":
		return "End the current lease first."
	if not TENANTS.has(tenant):
		return "Choose a tenant type."
	if not accessible(cell):
		return "Connect the unit to the entrance with corridors."
	if cash < LEASE_FEE:
		return "Not enough funds for the leasing fee."
	cash -= LEASE_FEE
	tiles[cell]["tenant"] = tenant
	return tenant + " is now leased."

func end_lease(cell: Vector2i) -> String:
	if tiles.get(cell,{}).get("tenant","") == "":
		return "No active lease on this unit."
	tiles[cell]["tenant"] = ""
	return "Lease ended. Unit is vacant."

func hire(team: String) -> String:
	if not STAFF.has(team):
		return "Choose a service."
	if services[team] >= 10:
		return "This team is at its prototype limit."
	if cash < int(STAFF[team]["hire"]):
		return "Not enough funds to hire."
	cash -= int(STAFF[team]["hire"])
	services[team] += 1
	return team + " team hired."

func dismiss(team: String) -> String:
	if not services.has(team) or services[team] <= 0:
		return "No staff in that team."
	services[team] -= 1
	return team + " team reduced."

func upgrade(kind: String) -> String:
	if kind not in ["parking","power"]:
		return "Choose an infrastructure upgrade."
	var level: int = parking if kind == "parking" else power
	var cost: int = (PARKING_COST if kind == "parking" else POWER_COST) * level
	if level >= 8:
		return "Prototype upgrade limit reached."
	if cash < cost:
		return "Not enough funds for the upgrade."
	cash -= cost
	if kind == "parking":
		parking += 1
	else:
		power += 1
	return kind.capitalize() + " upgraded."

func forecast() -> Dictionary:
	var paths := connected_paths()
	var count := 0
	var units := 0
	var demand := 0
	var rent := 0
	var load := 0
	var active: Array[Vector2i] = []
	var mix: Dictionary = {}
	for cell in tiles:
		var info: Dictionary = tiles[cell]
		if info["kind"] == "unit":
			units += 1
		var tenant: String = info.get("tenant","")
		if tenant != "" and accessible(cell,paths):
			var spec: Dictionary = TENANTS[tenant]
			count += 1
			active.append(cell)
			demand += int(spec["demand"])
			rent += int(spec["rent"])
			load += int(spec["power"])
			mix[tenant] = true
	var corridor_count: int = tiles.size() - units
	var power_capacity: int = power * 75
	var parking_capacity: int = parking * 75 + services["Parking"] * 30
	var cleaning_need: int = maxi(1, ceili(float(tiles.size())/15.0))
	var security_need: int = maxi(1, ceili(float(count)/3.0))
	var maintenance_need: int = maxi(1, ceili(float(load)/60.0))
	var stock_need: int = maxi(1, ceili(float(count)/3.0))
	var quality := 1.0
	if count > 0:
		quality -= 0.12 * (1.0 - minf(1.0, float(services["Cleaning"])/cleaning_need))
		quality -= 0.10 * (1.0 - minf(1.0, float(services["Security"])/security_need))
		quality -= 0.12 * (1.0 - minf(1.0, float(services["Maintenance"])/maintenance_need))
		quality -= 0.08 * (1.0 - minf(1.0, float(services["Stock handling"])/stock_need))
		quality -= 0.10 * (1.0 - minf(1.0, float(services["Parking"]+parking)/maxi(1,ceili(demand/75.0))))
		quality *= minf(1.0,float(power_capacity)/maxi(1,load))
	quality = clampf(quality,0.20,1.0)
	var visitors := roundi(float(demand) * (0.82 + reputation/220.0) * quality * (1.0 + 0.055 * maxi(0,mix.size()-1)))
	visitors = mini(visitors,parking_capacity)
	# Independent tenants pay rent; operational failures reduce reliable collection.
	var rent_income := roundi(rent * (0.45 + 0.55 * quality) * minf(1.0, float(visitors + 8)/maxi(1,demand)))
	var costs := units * 22 + corridor_count * 9 + parking * 28 + power * 48 + roundi(load * 1.2)
	for team in STAFF:
		costs += int(STAFF[team]["daily"]) * int(services[team])
	return {"units":units,"leased":count,"paths":paths.size(),"demand":demand,"visitors":visitors,
		"quality":quality,"rent":rent_income,"expenses":costs,"profit":rent_income-costs,
		"power_load":load,"power_capacity":power_capacity,"parking_capacity":parking_capacity,
		"cleaning_need":cleaning_need,"security_need":security_need,"maintenance_need":maintenance_need,
		"stock_need":stock_need,"active":active}

func advance_day() -> Dictionary:
	var metrics := forecast()
	last_report = metrics.duplicate(true)
	last_report.erase("active")
	last_report["day"] = day
	cash += int(metrics["profit"])
	total_profit += int(metrics["profit"])
	if metrics["leased"] == 0:
		reputation = maxf(20.0,reputation - 1.0)
	else:
		var target: float = clampf(float(metrics["quality"])*88.0 + minf(10.0,float(metrics["visitors"])/18.0),15.0,100.0)
		reputation = clampf(lerpf(reputation,target,0.16),10.0,100.0)
	day += 1
	return last_report

func achieved() -> bool:
	var metrics := forecast()
	return metrics["leased"] >= 6 and metrics["visitors"] >= 150 and metrics["profit"] > 0

func snapshot() -> Dictionary:
	var rows: Array = []
	for cell in tiles:
		rows.append({"x":cell.x,"z":cell.y,"kind":tiles[cell]["kind"],"tenant":tiles[cell].get("tenant","")})
	return {"version":1,"cash":cash,"day":day,"reputation":reputation,"parking":parking,"power":power,
		"services":services.duplicate(),"tiles":rows,"total_profit":total_profit,"last_report":last_report.duplicate(true)}

func restore(data: Dictionary) -> bool:
	if data.get("version",0) != 1 or not data.get("tiles",[]) is Array or not data.get("services",{}) is Dictionary:
		return false
	var incoming: Dictionary = {}
	for row in data["tiles"]:
		if not row is Dictionary or not row.has("x") or not row.has("z"):
			return false
		var cell := Vector2i(int(row["x"]),int(row["z"]))
		var kind: String = row.get("kind","")
		var tenant: String = row.get("tenant","")
		if not inside(cell) or incoming.has(cell) or kind not in ["unit","corridor"] or (tenant != "" and (kind != "unit" or not TENANTS.has(tenant))):
			return false
		incoming[cell] = {"kind":kind}
		if kind == "unit":
			incoming[cell]["tenant"] = tenant
	if incoming.get(ENTRANCE,{}).get("kind","") != "corridor":
		return false
	var restored_staff: Dictionary = {}
	for team in STAFF:
		restored_staff[team] = clampi(int(data["services"].get(team,0)),0,10)
	tiles = incoming
	cash = clampi(int(data.get("cash",START_CASH)),-100000000,100000000)
	day = maxi(1,int(data.get("day",1)))
	reputation = clampf(float(data.get("reputation",56.0)),10.0,100.0)
	parking = clampi(int(data.get("parking",1)),1,8)
	power = clampi(int(data.get("power",1)),1,8)
	services = restored_staff
	total_profit = int(data.get("total_profit",0))
	var report: Variant = data.get("last_report",{})
	last_report = report if report is Dictionary else {}
	return true
