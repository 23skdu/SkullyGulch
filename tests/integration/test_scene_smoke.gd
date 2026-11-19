extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_every_routed_scene_loads() -> void:
	for key: StringName in SceneRoute.all_keys():
		var path: String = SceneRoute.path_for(key)
		assert_true(ResourceLoader.exists(path), "missing scene for %s" % key)
		var packed: PackedScene = load(path) as PackedScene
		assert_not_null(packed, "could not load %s" % key)
		if packed != null:
			add_child_autofree(packed.instantiate())
