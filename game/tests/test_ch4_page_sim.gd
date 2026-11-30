extends "res://tests/support/test_case.gd"
## Chapter 4: Wren alone can't get round either end of the page into Ollie's lane, so his lamp is
## always needed (the other solo checks are in test_ch4_solo_sim.gd; one file each keeps both under
## the runner's watchdog).

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const Ch4 = preload("res://scripts/chapters/ch4/build.gd")


func _sim() -> Sim:
	var sim := Sim.new(self)
	sim.level = own(Registry.build("ch4"))
	await sim.step(10)
	return sim


## Wren tries to get into Ollie's lane round one end of the page (dir +1: the start end, -1: the
## far end): she runs off her floor's end, jumps, steers out past end_z, crosses x = 0 and comes
## back onto the floor. True when any try ends standing in Ollie's lane at floor height.
func _can_go_around_page_end(sim: Sim, end_z: float, dir: float) -> bool:
	var p: CharacterBody3D = sim.player("p1")
	var floor_end: float = Ch4.START_Z if dir > 0.0 else Ch4.END_Z
	var away := "p1_back" if dir > 0.0 else "p1_forward"
	var toward := "p1_forward" if dir > 0.0 else "p1_back"
	var respawns: int = sim.level.game_state.respawns
	for jump_off in [0.0, 0.3, 0.6]:
		for glide in [false, true]:
			p.teleport(Vector3(-0.5, 0.1, floor_end - dir * 1.5))
			await sim.step(30)
			var phase := 0
			Input.action_press(away)
			for i in 300:
				var z := p.global_position.z
				if phase == 0 and (z - floor_end) * dir >= jump_off - 0.7:
					Input.action_press("p1_jump")
					phase = 1
				elif phase == 1 and (z - end_z) * dir >= 0.5:
					Input.action_release(away)
					Input.action_press("p1_right")
					if not glide:
						Input.action_release("p1_jump")
					phase = 2
				elif phase == 2 and p.global_position.x >= 0.55:
					Input.action_release("p1_right")
					Input.action_press(toward)
					phase = 3
				elif phase == 3 and p.is_on_floor() and (floor_end - z) * dir > 0.5:
					break
				if p.global_position.y < -3.0 or sim.level.game_state.respawns > respawns:
					break
				await sim.step(1)
			for a in ["p1_back", "p1_jump", "p1_right", "p1_forward"]:
				Input.action_release(a)
			await sim.step(5)
			if sim.level.game_state.respawns == respawns and p.is_on_floor() and p.global_position.x > 0.3 and p.global_position.y > -0.5:
				return true
			respawns = sim.level.game_state.respawns
	return false


func test_wren_cannot_get_round_the_page_into_ollies_lane() -> void:
	var sim := await _sim()
	for dir in [1.0, -1.0]:
		var floor_end: float = Ch4.START_Z if dir > 0.0 else Ch4.END_Z
		for end_z in [floor_end, floor_end + dir * Ch4.OVERHANG]:
			assert_false(await _can_go_around_page_end(sim, end_z, dir), "no way round the page's end at z = %.1f" % end_z)
