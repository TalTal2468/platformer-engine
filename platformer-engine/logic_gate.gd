class_name LogicGate extends Node

enum Operation {AND, OR, XOR, NAND, NOR, XNOR}
enum XOR_logic_type {one_active, some_but_not_all_active, odd_number_active}
@export var target_buttons_and_gates: Array[NodePath] = []
@export var external_events: Array[Event] = []
@export var operation: Operation = Operation.AND
@export var xor_logic: XOR_logic_type = XOR_logic_type.some_but_not_all_active
var active := false

func _physics_process(_delta: float) -> void:
	var is_active := evaluate()
	if active != is_active:
		active = is_active
		var unique_events = {}
		for event in external_events:
			if event: unique_events[event] = true
		for gate_child in get_children():
			if gate_child is Event:
				unique_events[gate_child] = true
		for event in unique_events:
			if active: event.activate()
			else: event.deactivate()

func evaluate() -> bool:
	var total_count := 0
	var true_count := 0
	for path in target_buttons_and_gates:
		var node = get_node_or_null(path)
		if node is EventButton or node is LogicGate:
			total_count += 1
			if (node is EventButton and node.pressed == true) or (node is LogicGate and node.active == true):
				true_count += 1
	if total_count == 0: return false
	match operation:
		Operation.AND:
			return true_count == total_count
		Operation.OR:
			return true_count != 0
		Operation.XOR:
			match xor_logic:
				XOR_logic_type.one_active:
					return true_count == 1
				XOR_logic_type.some_but_not_all_active:
					return true_count != 0 and true_count != total_count
				XOR_logic_type.odd_number_active:
					return true_count % 2 == 1
		Operation.NAND:
			return true_count != total_count
		Operation.NOR:
			return true_count == 0
		Operation.XNOR:
			match xor_logic:
				XOR_logic_type.one_active:
					return true_count != 1
				XOR_logic_type.some_but_not_all_active:
					return true_count == 0 or true_count == total_count
				XOR_logic_type.odd_number_active:
					return true_count % 2 == 0
	return false
