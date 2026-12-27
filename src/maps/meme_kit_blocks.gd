extends "res://src/maps/meme_kit.gd"
## The same world as Meme Kit PvP in plain blocks with pixel pictures (memekitpvp_minecraft.glb, supplied by the owner). Same hall, same
## ladders and warps, in the same places; its vines were measured apart, the leaves have another shape.


func build() -> void:
	folder = "res://assets/maps/memekit_blocks/"
	parts = ["world"]
	vines = Vines.BLOCKS
	super()
	title = "Meme Kit PvP Blocks"
	info = "The same world of halls and gardens, one block at a time."


func _paint(m: BaseMaterial3D) -> void:
	super(m)
	if m:
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS # Sharp pixels.
		if m.resource_name in ["Blocks", "Cutout"]: # Its painted light leaves the gardens pitch dark: nobody could see who hits them.
			m.emission_enabled = true
			m.emission = Color.BLACK
			m.emission_texture = m.albedo_texture
			m.emission_energy_multiplier = 0.14
