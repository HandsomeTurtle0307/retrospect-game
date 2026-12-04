extends Control
## 启动页：四段式（项目徽标 → 引擎与托管 → 光敏警告 → 内容提示），任意键跳过"当前这一页"。
##
## 第二屏有一段专门的入场编排：
##   一条竖线先出现 → 向右滑 → 左侧浮出 Godot 标志 → 标志与线一起向左归位
##   → 右侧滑出 GitHub 标志。
## 用一条线做视觉轴，两端的标志最后对称分开 —— 比"两个图标一起淡入"更有节奏。

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

const FADE_IN := 0.55
const FADE_OUT := 0.42
const RISE := 10.0
const HOLDS := [3.8, 4.8, 8.5, 8.2, 9.5]  # 光敏警告、内容提示、医疗声明文字长，停留给足阅读时间

# 第二屏的版式常量（设计分辨率 1600×900）
const LOGO_SIZE := Vector2(340, 138)
const RULE_HEIGHT := 92
const MARK_SIZE := 106
const GAP := 58.0        # 标志与竖线之间的空隙
const SLIDE := 178.0     # 竖线第一段向右滑动的距离
const REPO_WIDTH := 200.0

@onready var screens: Control = $Screens
@onready var dash_nodes: Array[Node] = [$Progress/Dash0, $Progress/Dash1, $Progress/Dash2, $Progress/Dash3, $Progress/Dash4]
@onready var hint: Label = $Hint

@onready var s1: Control = $Screens/S1
@onready var s1_logo: TextureRect = $Screens/S1/GodotLogo
@onready var s1_rule: ColorRect = $Screens/S1/Rule
@onready var s1_mark: TextureRect = $Screens/S1/GithubMark
@onready var s1_repo: Label = $Screens/S1/GithubRepo
@onready var s1_credit: Label = $Screens/S1/Credit
@onready var s1_word: Label = $Screens/S1/GithubWord
@onready var s1_license: Label = $Screens/S1/LicenseNote

var _advance := false
var _running := false


func _ready() -> void:
	for screen in screens.get_children():
		screen.modulate.a = 0.0
		screen.visible = false

	hint.modulate.a = 0.0
	_running = true
	_run()


func _unhandled_input(event: InputEvent) -> void:
	if not _running or _advance:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_advance = true
	elif event is InputEventMouseButton and event.pressed:
		_advance = true
	elif event is InputEventScreenTouch and event.pressed:
		_advance = true


func _run() -> void:
	var list := screens.get_children()

	var hint_tween := create_tween()
	hint_tween.tween_interval(1.4)
	hint_tween.tween_property(hint, "modulate:a", 1.0, 0.8)

	for index in list.size():
		var screen: Control = list[index]
		_advance = false
		_mark_progress(index)

		if index == 1:
			await _play_engine_intro()
		elif index == 0:
			await _play_title_intro(screen)
		else:
			await _fade_in_staggered(screen)

		if not _advance:
			await _hold(HOLDS[index] if index < HOLDS.size() else 3.0)

		await _fade_out(screen)
		_advance = false

	_running = false
	SceneTransition.change_scene(MAIN_MENU)


# ---------------- 第二屏：竖线 + 双标志 ----------------

func _play_engine_intro() -> void:
	var center := screens.size * 0.5
	var rule_final := Vector2(center.x, center.y - RULE_HEIGHT * 0.5)
	var logo_final := Vector2(center.x - GAP - LOGO_SIZE.x, center.y - LOGO_SIZE.y * 0.5)
	var mark_final := Vector2(center.x + GAP, center.y - MARK_SIZE * 0.5)
	var repo_final := Vector2(center.x + GAP - (REPO_WIDTH - MARK_SIZE) * 0.5,
		mark_final.y + MARK_SIZE + 16.0)

	s1.visible = true
	s1.modulate.a = 1.0

	# 起始状态：只有一条竖线，停在正中
	s1_rule.position = rule_final
	s1_rule.size = Vector2(1, RULE_HEIGHT)
	s1_rule.modulate.a = 0.0

	s1_logo.position = logo_final
	s1_logo.size = LOGO_SIZE
	s1_logo.modulate.a = 0.0

	s1_mark.position = mark_final
	s1_mark.size = Vector2(MARK_SIZE, MARK_SIZE)
	s1_mark.modulate.a = 0.0

	# GitHub 字样：量出实际宽度，仓库名按"图标 + 字样"整体的宽度居中
	s1_word.reset_size()
	var word_w: float = s1_word.size.x
	var group_w: float = MARK_SIZE + 30.0 + word_w
	s1_word.position = Vector2(mark_final.x + MARK_SIZE + 30.0,
		mark_final.y + (MARK_SIZE - s1_word.size.y) * 0.5)
	s1_word.modulate.a = 0.0

	repo_final = Vector2(mark_final.x + (group_w - REPO_WIDTH) * 0.5,
		mark_final.y + MARK_SIZE + 16.0)
	s1_repo.position = repo_final
	s1_repo.modulate.a = 0.0

	s1_credit.modulate.a = 0.0
	s1_license.modulate.a = 0.0

	# 1. 竖线从中心向上生长
	s1_rule.modulate.a = 1.0
	s1_rule.size = Vector2(1, 0)
	s1_rule.position = Vector2(rule_final.x, rule_final.y + RULE_HEIGHT)
	var grow := create_tween()
	grow.set_parallel(true)
	grow.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	grow.tween_property(s1_rule, "size:y", float(RULE_HEIGHT), 0.35)
	grow.tween_property(s1_rule, "position:y", rule_final.y, 0.35)
	await grow.finished
	var lic := create_tween()
	lic.tween_property(s1_license, "modulate:a", 1.0, 0.6)
	if _advance:
		return _snap_engine_intro(rule_final, logo_final, mark_final, repo_final)

	# 2. 竖线向右滑
	await _tween_prop(s1_rule, "position:x", rule_final.x + SLIDE, 0.50)
	if _advance:
		return _snap_engine_intro(rule_final, logo_final, mark_final, repo_final)

	# 3. 左侧浮出引擎标（与线保持空隙）
	s1_logo.position = Vector2(s1_rule.position.x - GAP - LOGO_SIZE.x, logo_final.y)
	var logo_in := create_tween()
	logo_in.set_parallel(true)
	logo_in.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	logo_in.tween_property(s1_logo, "modulate:a", 1.0, 0.55)
	logo_in.tween_property(s1_logo, "position:y", logo_final.y, 0.55)
	await logo_in.finished
	if _advance:
		return _snap_engine_intro(rule_final, logo_final, mark_final, repo_final)

	# 4. 标志与竖线一起向左归位
	var together := create_tween()
	together.set_parallel(true)
	together.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
	together.tween_property(s1_rule, "position:x", rule_final.x, 0.62)
	together.tween_property(s1_logo, "position:x", logo_final.x, 0.62)
	await together.finished
	if _advance:
		return _snap_engine_intro(rule_final, logo_final, mark_final, repo_final)

	# 5. 右侧滑出 GitHub 标志
	s1_mark.position = Vector2(mark_final.x + 22.0, mark_final.y)
	var mark_in := create_tween()
	mark_in.set_parallel(true)
	mark_in.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	mark_in.tween_property(s1_mark, "modulate:a", 1.0, 0.45)
	mark_in.tween_property(s1_mark, "position:x", mark_final.x, 0.45)
	mark_in.tween_property(s1_word, "modulate:a", 1.0, 0.45)
	await mark_in.finished

	var repo_in := create_tween()
	repo_in.tween_property(s1_repo, "modulate:a", 1.0, 0.35)

	# 署名最后才浮现：它是"必须写"，但不该抢画面
	var credit_in := create_tween()
	credit_in.tween_interval(0.25)
	credit_in.tween_property(s1_credit, "modulate:a", 1.0, 0.5)


func _snap_engine_intro(rule_final: Vector2, logo_final: Vector2,
		mark_final: Vector2, repo_final: Vector2) -> void:
	s1_rule.position = rule_final
	s1_logo.position = logo_final
	s1_mark.position = mark_final
	s1_repo.position = repo_final
	for node in [s1_rule, s1_logo, s1_mark, s1_repo, s1_credit, s1_word, s1_license]:
		node.modulate.a = 1.0


# ---------------- 通用动效 ----------------

func _fade_in(screen: Control) -> void:
	screen.visible = true
	screen.modulate.a = 0.0
	var base := screen.position
	screen.position = base + Vector2(0, RISE)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(screen, "modulate:a", 1.0, FADE_IN)
	tween.tween_property(screen, "position", base, FADE_IN + 0.1)
	await tween.finished


func _play_title_intro(screen: Control) -> void:
	# 第一屏编排：标题逐字浮现 → 分隔线从中心生长 → 英文名落款
	var title: Label = screen.get_node("Stack/Mark")
	var subtitle: Label = screen.get_node("Stack/Latin")
	var rule: ColorRect = screen.get_node("Stack/Rule")
	rule.custom_minimum_size.x = 0.0
	subtitle.modulate.a = 0.0

	await _fade_in(screen)

	title.visible_characters = 0
	var type_tween := create_tween()
	type_tween.tween_property(title, "visible_characters", title.text.length(), 0.7)
	await type_tween.finished

	if _advance:
		return _snap_title_intro(title, subtitle, rule)

	await _expand_rule(screen)

	var sub_tween := create_tween()
	sub_tween.tween_property(subtitle, "modulate:a", 1.0, 0.45)
	await sub_tween.finished


func _snap_title_intro(title: Label, subtitle: Label, rule: ColorRect) -> void:
	title.visible_characters = -1
	subtitle.modulate.a = 1.0
	rule.custom_minimum_size.x = 196.0


func _expand_rule(screen: Control) -> void:
	# 分隔线从中心向两侧生长 —— 第一屏唯一的"动"，点到为止
	var rule: ColorRect = screen.get_node("Stack/Rule")
	var full_width: float = rule.custom_minimum_size.x
	if full_width <= 0.0:
		full_width = 196.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(rule, "custom_minimum_size:x", full_width, 0.55)
	await tween.finished


func _fade_in_staggered(screen: Control) -> void:
	# 内容提示页：正文逐条浮现，引导阅读节奏（这一屏停留最久）
	screen.visible = true
	screen.modulate.a = 1.0
	var base := screen.position
	screen.position = base + Vector2(0, RISE)

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(screen, "position", base, FADE_IN + 0.1)

	var stack: Control = screen.get_node("Stack")
	var children := stack.get_children()
	for i in children.size():
		var child: Control = children[i]
		var t := create_tween()
		t.tween_interval(0.10 + i * 0.13)
		if child.name == "Title":
			# 页面标题打字浮现
			child.visible_characters = 0
			t.tween_property(child, "visible_characters", child.text.length(), 0.55)
		elif child is ColorRect:
			# 分隔线从中心生长
			var full: float = child.custom_minimum_size.x
			child.custom_minimum_size.x = 0.0
			t.tween_property(child, "custom_minimum_size:x", full, 0.45)
		else:
			child.modulate.a = 0.0
			t.tween_property(child, "modulate:a", 1.0, 0.4)
	await tween.finished


func _fade_out(screen: Control) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(screen, "modulate:a", 0.0, FADE_OUT)
	await tween.finished
	screen.visible = false


func _tween_prop(node: Object, property: String, value: Variant, seconds: float) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, property, value, seconds)
	await tween.finished


func _hold(seconds: float) -> void:
	# 用真实时间计时：窗口在后台时帧率会被节流，按帧累计会把停留时间压缩掉
	var started := Time.get_ticks_msec()
	while not _advance:
		await get_tree().process_frame
		if (Time.get_ticks_msec() - started) / 1000.0 >= seconds:
			return


func _mark_progress(active: int) -> void:
	for i in dash_nodes.size():
		var dash: ColorRect = dash_nodes[i]
		var target := Color(0.90, 0.88, 0.84, 1.0) if i == active else Color(0.90, 0.88, 0.84, 0.18)
		var tween := create_tween()
		tween.tween_property(dash, "color", target, 0.35).set_trans(Tween.TRANS_SINE)
