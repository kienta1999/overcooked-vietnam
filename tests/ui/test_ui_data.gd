extends GutTest
## Regressions found when running the exported game.


func test_ticket_lists_what_goes_into_a_prepared_part() -> void:
	assert_eq(UiData.ticket_parts("goi_cuon_tom"), UiData.recipe_parts("goi_cuon"))
	assert_eq(UiData.ticket_parts("pho_bo"), UiData.recipe_parts("pho_bo"))


func test_puffs_scale_so_waiting_particles_stay_hidden() -> void:
	var steam := FxVisuals.steam_loop(Color.WHITE)
	var mat := (steam.mesh as QuadMesh).material as StandardMaterial3D
	assert_true(mat.billboard_keep_scale)
	steam.free()
