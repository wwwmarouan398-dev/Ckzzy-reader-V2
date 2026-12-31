extends Node
class_name PostFX

# Motion blur intentionally completely removed for pin-sharp reading surfaces.
static func configure_sharp_viewport(vp: Viewport) -> void:
	vp.msaa_3d = Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.use_debanding = true
