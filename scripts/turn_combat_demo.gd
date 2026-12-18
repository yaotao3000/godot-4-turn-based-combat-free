extends Control

## Standalone Turn-Based RPG Combat & Status Buff Queue Starter (Godot 4.6, MIT)

var units: Array[Dictionary] = [
	{"id": "knight", "name": "Vanguard Lyra", "team": "ally", "hp": 120, "max_hp": 120, "spd": 14, "statuses": {"Ward": 2}},
	{"id": "mage", "name": "Arcanist Orin", "team": "ally", "hp": 84, "max_hp": 90, "spd": 16, "statuses": {"Haste": 1}},
	{"id": "goblin", "name": "Cinder Raider", "team": "enemy", "hp": 95, "max_hp": 110, "spd": 13, "statuses": {"Burn": 2}},
	{"id": "sentinel", "name": "Crypt Sentinel", "team": "enemy", "hp": 135, "max_hp": 150, "spd": 10, "statuses": {}}
]

var turn_idx := 0
var round_num := 1
var combat_log: Array[String] = [
	"Round 1 begins! Speed order sorted automatically.",
	"Vanguard Lyra raises Ward (+2 turns, -35% incoming damage).",
	"Arcanist Orin ignites Cinder Raider (Burn: 8 dmg/turn)."
]

var queue_lbl: Label
var allies_box: VBoxContainer
var enemies_box: VBoxContainer
var log_box: VBoxContainer
var actions_box: HBoxContainer
var _capture_frames := 0
var _capture_path := ""

func _ready() -> void:
	units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["spd"]) > int(b["spd"]))
	_build_ui()
	_refresh()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_path = arg.substr(10)
			_capture_frames = 4

func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#141822")
	add_child(bg)

	var top := PanelContainer.new()
	top.position = Vector2(28, 20)
	top.custom_minimum_size = Vector2(1224, 58)
	top.add_theme_stylebox_override("panel", _style(Color("#1e2434"), Color("#e06c64")))
	add_child(top)
	queue_lbl = Label.new()
	queue_lbl.add_theme_font_size_override("font_size", 17)
	queue_lbl.add_theme_color_override("font_color", Color("#f8e9d2"))
	top.add_child(queue_lbl)

	var mid := HBoxContainer.new()
	mid.position = Vector2(28, 96)
	mid.custom_minimum_size = Vector2(1224, 340)
	mid.add_theme_constant_override("separation", 24)
	add_child(mid)

	allies_box = _make_team_panel(mid, "PARTY", Color("#58b4e6"))
	enemies_box = _make_team_panel(mid, "ENEMIES", Color("#e06c64"))

	var act_panel := PanelContainer.new()
	act_panel.position = Vector2(28, 454)
	act_panel.custom_minimum_size = Vector2(1224, 72)
	act_panel.add_theme_stylebox_override("panel", _style(Color("#1d2331"), Color("#d6a656")))
	add_child(act_panel)
	actions_box = HBoxContainer.new()
	actions_box.add_theme_constant_override("separation", 14)
	act_panel.add_child(actions_box)

	var log_panel := PanelContainer.new()
	log_panel.position = Vector2(28, 542)
	log_panel.custom_minimum_size = Vector2(1224, 152)
	log_panel.add_theme_stylebox_override("panel", _style(Color("#181e2a"), Color("#475569")))
	add_child(log_panel)
	log_box = VBoxContainer.new()
	log_box.add_theme_constant_override("separation", 6)
	log_panel.add_child(log_box)

func _make_team_panel(parent: Control, heading: String, accent: Color) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _style(Color("#1b2130"), accent))
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var h := Label.new()
	h.text = heading
	h.add_theme_font_size_override("font_size", 16)
	h.add_theme_color_override("font_color", accent)
	v.add_child(h)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 14)
	v.add_child(inner)
	return inner

func _add_log(msg: String) -> void:
	combat_log.append(msg)
	if combat_log.size() > 5:
		combat_log.pop_front()

func _advance_turn(action: String) -> void:
	var actor := units[turn_idx]
	if actor["statuses"].has("Burn"):
		actor["hp"] = maxi(0, int(actor["hp"]) - 8)
		_add_log("%s takes 8 Burn damage!" % actor["name"])
	for k in actor["statuses"].keys():
		actor["statuses"][k] -= 1
		if int(actor["statuses"][k]) <= 0:
			actor["statuses"].erase(k)

	var target := units[2] if actor["team"] == "ally" else units[0]
	match action:
		"strike":
			var dmg := 18
			if target["statuses"].has("Ward"):
				dmg = int(round(dmg * 0.65))
			target["hp"] = maxi(0, int(target["hp"]) - dmg)
			_add_log("%s strikes %s for %d damage." % [actor["name"], target["name"], dmg])
		"ward":
			actor["statuses"]["Ward"] = 2
			_add_log("%s applies Ward (2 turns)." % actor["name"])
		"burn":
			target["statuses"]["Burn"] = 2
			target["hp"] = maxi(0, int(target["hp"]) - 10)
			_add_log("%s scorches %s (10 dmg + Burn 2t)." % [actor["name"], target["name"]])

	turn_idx = (turn_idx + 1) % units.size()
	if turn_idx == 0:
		round_num += 1
	_refresh()

func _refresh() -> void:
	var names: Array[String] = []
	for i in range(units.size()):
		var tag: String = "▶ " + units[i]["name"] if i == turn_idx else units[i]["name"]
		names.append("%s (SPD %d)" % [tag, units[i]["spd"]])
	queue_lbl.text = "ROUND %d  |  TURN ORDER:  %s" % [round_num, "   →   ".join(names)]

	for box in [allies_box, enemies_box, actions_box, log_box]:
		for c in box.get_children():
			c.queue_free()

	for i in range(units.size()):
		var u := units[i]
		var card := VBoxContainer.new()
		var st_parts: Array[String] = []
		for k in u["statuses"]:
			st_parts.append("[%s %dt]" % [k, u["statuses"][k]])
		var title := Label.new()
		title.text = "%s%s   HP %d / %d   %s" % ["★ " if i == turn_idx else "", u["name"], u["hp"], u["max_hp"], " ".join(st_parts)]
		title.add_theme_font_size_override("font_size", 17)
		card.add_child(title)
		var bar := ProgressBar.new()
		bar.max_value = u["max_hp"]
		bar.value = u["hp"]
		bar.custom_minimum_size = Vector2(0, 22)
		card.add_child(bar)
		(allies_box if u["team"] == "ally" else enemies_box).add_child(card)

	var actor := units[turn_idx]
	var who := Label.new()
	who.text = "Active Turn: %s   " % actor["name"]
	who.add_theme_color_override("font_color", Color("#f5c85c"))
	actions_box.add_child(who)
	for act in [["Strike (18 dmg)", "strike"], ["Cast Ward (2t)", "ward"], ["Scorch + Burn (2t)", "burn"]]:
		var b := Button.new()
		b.text = act[0]
		b.pressed.connect(func() -> void: _advance_turn(act[1]))
		actions_box.add_child(b)

	for line in combat_log:
		var l := Label.new()
		l.text = "• " + line
		l.add_theme_color_override("font_color", Color("#cbd5e1"))
		log_box.add_child(l)

func _process(_delta: float) -> void:
	if _capture_frames > 0:
		_capture_frames -= 1
		if _capture_frames == 0 and _capture_path != "":
			get_viewport().get_texture().get_image().save_png(_capture_path)
			get_tree().quit()
