extends Node3D

@onready var world_cells: WorldCells = $WorldCells
@onready var fps_label: Label = $UserInterface/FPSLabel
@onready var life_label: Label = $UserInterface/ResourcesBar/MarginContainer/HBoxContainer/LifeLabel
@onready var water_label: Label = $UserInterface/ResourcesBar/MarginContainer/HBoxContainer/WaterLabel
@onready var tree_count_label: Label = $UserInterface/ResourcesBar/MarginContainer/HBoxContainer/TreeCountLabel
@onready var science_label: Label = $UserInterface/ResourcesBar/MarginContainer/HBoxContainer/ScienceLabel
@onready var pause_button: Button = $UserInterface/PauseButton
@onready var pause_menu: PauseMenu = $UserInterface/PauseMenu
@onready var threat_treatment_panel: ThreatTreatmentPanel = $UserInterface/ThreatTreatmentPanel
@onready var purchase_cost_panel: PanelContainer = $UserInterface/PurchaseCostPanel
@onready var purchase_cost_label: Label = $UserInterface/PurchaseCostPanel/MarginContainer/VBoxContainer/PurchaseCostLabel
@onready var purchase_confirm_button: Button = $UserInterface/PurchaseCostPanel/MarginContainer/VBoxContainer/PurchaseButtons/ConfirmButton
@onready var purchase_cancel_button: Button = $UserInterface/PurchaseCostPanel/MarginContainer/VBoxContainer/PurchaseButtons/CancelButton

const PURCHASE_PANEL_HEIGHT_OFFSET: float = 3.0

var _purchase_prompt_active: bool = false
var _purchase_target_cell: HexCell

func _ready() -> void:
	purchase_cost_panel.hide()
	purchase_confirm_button.hide()
	purchase_cancel_button.hide()
	pause_button.pressed.connect(pause_menu.open_pause_menu)
	world_cells.threat_treatment_requested.connect(_on_threat_treatment_requested)
	world_cells.level_up_confirmation_requested.connect(_on_level_up_confirmation_requested)
	world_cells.purchase_confirmation_requested.connect(_on_purchase_confirmation_requested)
	world_cells.purchase_confirmation_closed.connect(_on_purchase_confirmation_closed)
	purchase_confirm_button.pressed.connect(_on_purchase_confirm_pressed)
	purchase_cancel_button.pressed.connect(world_cells.cancel_tile_purchase)
	threat_treatment_panel.cure_requested.connect(_on_cure_requested)
	threat_treatment_panel.level_up_confirmed.connect(_on_level_up_confirmed)
	threat_treatment_panel.interaction_lock_changed.connect(world_cells.set_map_interaction_locked)


func _process(_delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	life_label.text = "Vida: %d" % world_cells.life
	water_label.text = "Água: %d" % world_cells.water
	tree_count_label.text = "Árvores: %d" % world_cells.generated_tree_count
	science_label.text = "Ciência: %d" % world_cells.science
	_update_purchase_panel_position()


func _on_threat_treatment_requested(cell: HexCell) -> void:
	threat_treatment_panel.open_for_treatment(cell, world_cells.life, world_cells.water)


func _on_level_up_confirmation_requested(cell: HexCell) -> void:
	threat_treatment_panel.open_for_level_up(cell, world_cells.life, world_cells.water)


func _on_cure_requested(cell: HexCell, risk: ThreatManager.CureRisk) -> void:
	var result := world_cells.attempt_threat_cure_all(cell, risk)
	threat_treatment_panel.handle_cure_result(result, world_cells.life, world_cells.water)


func _on_level_up_confirmed(cell: HexCell) -> void:
	cell.confirm_level_up()
	if cell.level_up_pending:
		threat_treatment_panel.handle_level_up_result(cell, world_cells.life, world_cells.water)
	else:
		threat_treatment_panel.close_panel()


func _on_purchase_confirmation_requested(cell: HexCell, life_cost: int, available_life: int) -> void:
	_purchase_prompt_active = true
	_purchase_target_cell = cell
	var available_status := "Disponível: %d Vida" % available_life
	if available_life < life_cost:
		available_status = "Faltam %d Vida" % (life_cost - available_life)
	purchase_cost_label.text = "Desbloquear tile: %d Vida\n%s" % [life_cost, available_status]
	purchase_confirm_button.disabled = available_life < life_cost
	purchase_confirm_button.show()
	purchase_cancel_button.show()
	purchase_cost_panel.show()
	_update_purchase_panel_position()


func _on_purchase_confirmation_closed() -> void:
	_purchase_prompt_active = false
	_purchase_target_cell = null
	purchase_confirm_button.hide()
	purchase_cancel_button.hide()
	purchase_cost_panel.hide()


func _on_purchase_confirm_pressed() -> void:
	if not world_cells.confirm_tile_purchase():
		purchase_cost_label.text = "Não foi possível desbloquear este tile."


func _update_purchase_panel_position() -> void:
	if not _purchase_prompt_active or not is_instance_valid(_purchase_target_cell):
		return

	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return

	var world_position: Vector3 = _purchase_target_cell.global_position + Vector3.UP * PURCHASE_PANEL_HEIGHT_OFFSET
	var screen_position: Vector2 = camera.unproject_position(world_position)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if camera.is_position_behind(world_position):
		screen_position = Vector2(viewport_size.x * 0.5, 24.0)

	purchase_cost_panel.position = Vector2(
		clampf(screen_position.x - purchase_cost_panel.size.x * 0.5, 0.0, maxf(0.0, viewport_size.x - purchase_cost_panel.size.x)),
		clampf(screen_position.y - purchase_cost_panel.size.y, 0.0, maxf(0.0, viewport_size.y - purchase_cost_panel.size.y))
	)
