class_name OptimizedCspUtilityAgent
extends OptimizedCspAgent

## [OPTIMIZED CSP + UTILITY AGENT]
##
## Meng-extend OptimizedCspAgent dengan menambahkan mekanisme Expected Information
## Utility pada fase tebakan (guessing). Alih-alih hanya membandingkan sel dengan
## risiko yang persis sama (EPS), agen mempertimbangkan seluruh kandidat dalam batas
## toleransi risiko `utility_margin` (default 0.02) dan memilih langkah dengan skor
## utilitas informasi (peluang angka 0 / cascade + jumlah tetangga tertutup) tertinggi.

var utility_margin: float = 0.02


func _init() -> void:
	super()
	display_name = "CSP Optimized + Utility"
	description = "CSP Optimized + pemilihan tebakan berbasis utilitas informasi dalam margin risiko"


func get_options_schema() -> Array:
	var schema := super.get_options_schema()
	schema.append({
		"key": "utility_margin",
		"label": "Toleransi risiko utilitas",
		"type": "float",
		"default": 0.02,
		"min": 0.0,
		"max": 0.20,
		"step": 0.01,
	})
	return schema


func configure(p_options: Dictionary) -> void:
	super.configure(p_options)
	utility_margin = clampf(float(p_options.get("utility_margin", utility_margin)), 0.0, 0.20)


func _best_guess(
	stats: Array,
	outside_cells: Array,
	remaining_mines: int,
	ctx: Dictionary
) -> AgentMove:
	var width: int = ctx["width"]
	var height: int = ctx["height"]

	var risk_map: Dictionary = {}
	var expected_frontier := 0.0
	var min_risk := 2.0
	for st in stats:
		var cells: Array = st["cells"]
		var risks: PackedFloat64Array = st["risk"]
		for j in cells.size():
			risk_map[int(cells[j])] = risks[j]
			expected_frontier += risks[j]
			if risks[j] < min_risk:
				min_risk = risks[j]

	var outside_risk := 2.0
	if not outside_cells.is_empty():
		outside_risk = clampf(
			(float(remaining_mines) - expected_frontier) / float(outside_cells.size()),
			0.0,
			1.0
		)
		if outside_risk < min_risk:
			min_risk = outside_risk

	# Evaluasi seluruh sel frontier yang masuk dalam batas toleransi (min_risk + utility_margin)
	var best_cell := -1
	var best_info := Vector2(-1.0, -1.0)
	var risk_threshold := min_risk + utility_margin

	for key in risk_map.keys():
		var cell := int(key)
		var r: float = risk_map[key]
		if r > risk_threshold + EPS:
			continue
		var info := _guess_info(cell, r, risk_map, outside_risk, ctx)
		if best_cell == -1 or _utility_better(info, r, cell, best_info, float(risk_map.get(best_cell, 2.0)), best_cell):
			best_cell = cell
			best_info = info

	var best_risk := min_risk
	if best_cell != -1:
		best_risk = float(risk_map[best_cell])

	# Bandingkan juga dengan kandidat terbaik di luar frontier jika risikonya masuk margin
	if not outside_cells.is_empty() and outside_risk <= risk_threshold + EPS:
		var pick := _pick_outside(outside_cells, width, height)
		var pick_cell: int = pick["cell"]
		var pick_info := _guess_info(pick_cell, outside_risk, risk_map, outside_risk, ctx)
		if best_cell == -1 or _utility_better(pick_info, outside_risk, pick_cell, best_info, best_risk, best_cell):
			return _outside_move_at(pick, outside_risk, width)

	if best_cell == -1:
		return AgentMove.none("Tidak ada kandidat langkah")

	var guess := AgentMove.reveal(
		best_cell,
		"Tebakan utilitas berisiko %.1f%% pada sel (%d,%d) (peluang kosong %.0f%%, tetangga %d)"
		% [best_risk * 100.0, best_cell % width, best_cell / width, best_info.x * 100.0, int(best_info.y)],
		true,
		best_risk
	)
	guess.nodes = _nodes
	return guess


## Membandingkan dua kandidat tebakan berdasarkan utilitas informasi:
## 1. Peluang memicu cascade (p_zero) lebih tinggi secara signifikan
## 2. Jumlah tetangga tertutup yang terbuka informasinya lebih banyak
## 3. Tie-breaker: risiko lebih kecil, lalu indeks sel terkecil
func _utility_better(
	a_info: Vector2,
	a_risk: float,
	a_cell: int,
	b_info: Vector2,
	b_risk: float,
	b_cell: int
) -> bool:
	if absf(a_info.x - b_info.x) > EPS:
		return a_info.x > b_info.x
	if a_info.y != b_info.y:
		return a_info.y > b_info.y
	if absf(a_risk - b_risk) > EPS:
		return a_risk < b_risk
	return a_cell < b_cell