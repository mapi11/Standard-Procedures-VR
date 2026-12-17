extends RefCounted

var markers=preload("res://markers.gd").new()
var viewport:SubViewport
var surface:MeshInstance3D

func setup(parent,head):
    # The game's world annotations live on the default canvas. Separate CanvasLayers
    # (inventory, pause, paperdoll) remain exclusive to the desktop viewport.
    viewport=SubViewport.new()
    viewport.disable_3d=true
    viewport.transparent_bg=true
    viewport.gui_disable_input=true
    viewport.world_2d=parent.get_tree().root.world_2d
    viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    parent.add_child(viewport)
    markers.setup(parent,viewport)
    surface=MeshInstance3D.new()
    surface.mesh=QuadMesh.new()
    surface.layers=1<<19
    surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var mat=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_texture=viewport.get_texture()
    mat.no_depth_test=true
    mat.render_priority=3
    surface.material_override=mat
    surface.hide()
    head.add_child(surface)

func update(cam,head,shown,body=null):
    markers.update(body,head,shown)
    surface.visible=shown
    if not shown:
        viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
        return
    var root=head.get_tree().root
    var size=root.get_visible_rect().size
    if size.x<1 or size.y<1: return
    if viewport.world_2d!=root.world_2d: viewport.world_2d=root.world_2d
    if viewport.size!=Vector2i(size): viewport.size=Vector2i(size)
    viewport.canvas_transform=root.canvas_transform
    viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    # Match the desktop camera frustum, including the small lag of the avatar's yaw.
    var distance=1.6
    var span=2.0*distance*tan(deg_to_rad(cam.fov)*0.5)
    var dims=size*(span/(size.y if cam.keep_aspect==Camera3D.KEEP_HEIGHT else size.x))
    if surface.mesh.size!=dims: surface.mesh.size=dims
    var basis=cam.global_basis.orthonormalized()
    surface.global_transform=Transform3D(basis,head.global_position-basis.z*distance)
