extends Node

var vision=preload("res://vision.gd").new()
var touch=preload("res://touch.gd").new()
var hands=preload("res://poses.gd").new()
var grip=preload("res://grab.gd").new()
var ammo=preload("res://ammo.gd").new()
var auto_center=false
var focus_frames=0
var view: SubViewport
var origin: XROrigin3D
var head: XRCamera3D
var base := Vector3.ZERO
var centered := false
var previous := false
var enabled := false
var annotations=preload("res://annotations.gd").new()
var panel_valid=false
var panel_kind=""
var panel: MeshInstance3D

func _ready():
    print("Standard-Procedures-VR 1.0.2 loaded")
    process_mode=Node.PROCESS_MODE_ALWAYS
    add_child(hands)
    set_process(hands.share)
    var xr := XRServer.find_interface("OpenXR")
    if not xr or not xr.is_initialized():
        print("SPVR: OpenXR unavailable")
        return
    process_mode = Node.PROCESS_MODE_ALWAYS
    var icon_path=OS.get_executable_path().get_base_dir().path_join("Standard-Procedures-VR.ico")
    if OS.get_name()=="Windows" and FileAccess.file_exists(icon_path):
        DisplayServer.set_native_icon(icon_path)
    process_priority = 10000
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    view = SubViewport.new()
    view.size = xr.get_render_target_size()
    view.use_xr = true
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(view)
    origin = XROrigin3D.new()
    view.add_child(origin)
    head = XRCamera3D.new()
    origin.add_child(head)
    vision.setup(head)
    ammo.setup(origin)
    touch.hud.setup(head)
    get_window().focus_entered.connect(request_center)
    xr.session_focussed.connect(request_center)
    xr.pose_recentered.connect(request_center)
    xr.user_presence_changed.connect(presence_changed)
    add_child(touch)
    touch.setup(origin)
    touch.controls.setup(head)
    grip.vr=self
    add_child(grip)
    panel = MeshInstance3D.new()
    var quad := QuadMesh.new()
    quad.size = Vector2(1.6, 0.9)
    panel.mesh = quad
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture = get_tree().root.get_texture()
    panel.material_override = mat
    panel.layers = 1 << 19
    panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    origin.add_child(panel)
    touch.hud.vip.guide.reparent(panel,false)
    touch.hud.vip.guide.position=Vector3(0,-0.36,0.02)
    annotations.setup(self,head)
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.no_depth_test=true
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.render_priority=120
    set_process(true)
    print("SPVR: OpenXR ready")

var heading=preload("res://heading.gd").new()
var manual=false
var state=""
var masked
var restore_layer=false

func place_screen(kind):
    if kind!=panel_kind or touch.place_panel: panel_valid=false
    panel_kind=kind
    touch.place_panel=false
    if panel_valid or not panel.visible or not head.transform.is_finite(): return
    var forward=-head.basis.z
    forward.y=0
    if forward.length_squared()<0.01: return
    var facing=Basis.looking_at(forward.normalized(),Vector3.UP)
    panel.transform=Transform3D(facing,head.position-facing.z*1.35)
    panel_valid=not head.position.is_zero_approx()

func request_center():
    panel_valid=false
    auto_center=true
    focus_frames=2

func presence_changed(present):
    if present: request_center()

func on_mode(next):
    if next=="first person" and state!=next:
        auto_center=true
        focus_frames=0
    state=next

func center_position(position,manual_reset):
    if not position.is_finite(): return
    if not manual_reset:
        if not auto_center or state!="first person": return
        if focus_frames>0:
            focus_frames-=1
            return
    base=position
    centered=true
    auto_center=false
    focus_frames=0
    print("SPVR recentered ", "full" if manual_reset else "position")

func restore_camera():
    if is_instance_valid(masked) and restore_layer: masked.set_cull_mask_value(20,true)
    masked=null
    restore_layer=false

var melee_offset=Vector3.ZERO
var melee_actor=0
var melee_recovery=0.0

func stable_eye(body,eye,dt):
    # Filter only avatar head recoil, never actual headset motion or locomotion.
    var offset=eye-body.global_position
    if melee_actor!=body.get_instance_id():
        melee_actor=body.get_instance_id()
        melee_recovery=0.0
        melee_offset=offset
        return eye
    if grip.motion[0].swing>0 or grip.motion[1].swing>0:
        melee_recovery=0.25
    elif melee_recovery<=0.0:
        melee_offset=offset
        return eye
    # Ease back to the normal camera instead of snapping on the last swing frame.
    var step=minf(dt,0.033)
    var blend=smoothstep(0.0,0.25,melee_recovery)
    var rate=lerpf(24.0,3.0,blend)
    var delta_eye=(offset-melee_offset)*(1.0-exp(-rate*step))
    melee_offset+=delta_eye.limit_length(step*1.25)
    melee_recovery=maxf(0.0,melee_recovery-step)
    if melee_recovery<=0.0 and melee_offset.distance_to(offset)>0.001:
        melee_recovery=0.001
    return body.global_position+melee_offset

func eye_anchor(body,cam):
    const NEUTRAL=Vector3(0,0.07,0.067)
    if body.input_movement_state==2 or body.eyespoint.position.distance_squared_to(NEUTRAL)>0.000001:
        return body.head.to_global(NEUTRAL)
    return cam.global_position

# Hide only the desktop controls. Keep the paperdoll viewport and inventory
# nodes active so the XR sprites still receive live textures.
var desktop_ui
var desktop_panels=[]
var desktop_colors=[]

func desktop_hud(body,show_inventory):
    var ui=body.user_interface if is_instance_valid(body) else null
    if not is_instance_valid(ui) or ui!=desktop_ui or not is_instance_valid(desktop_ui):
        for i in desktop_panels.size():
            if is_instance_valid(desktop_panels[i]):
                desktop_panels[i].modulate=desktop_colors[i]
        desktop_panels.clear()
        desktop_colors.clear()
        desktop_ui=null
        if not is_instance_valid(ui): return
        desktop_ui=ui
        for path in ["ui_canvas/vitals","ui_canvas/inventory_display"]:
            var node=ui.get_node_or_null(path)
            desktop_panels.append(node)
            desktop_colors.append(node.modulate if node else Color.WHITE)
    for i in desktop_panels.size():
        var node=desktop_panels[i]
        if not is_instance_valid(node): continue
        var color=desktop_colors[i]
        if i==0 or not show_inventory: color.a=0.0
        if node.modulate!=color: node.modulate=color

func _exit_tree():
    desktop_hud(null,false)

func _process(dt):
    if not head:
        hands.tick(dt,self)
        return
    var cam=get_tree().root.get_camera_3d()
    var body=grip.local_body()
    var pressed=Input.is_key_pressed(KEY_F8)
    if pressed and not previous:
        manual=not manual
        centered=false
    previous=pressed
    enabled=cam!=null and (body!=null or manual)
    touch.tick(dt,self,body)
    desktop_hud(body if enabled else null,touch.inventory)
    var in_world=enabled and (not touch.flat or touch.inventory)
    vision.update(body if in_world else null)
    panel.visible=not in_world or touch.inventory
    touch.hud.draw(body,in_world and not panel.visible)
    var next="inventory" if touch.inventory and in_world else ("first person" if in_world else "menu")
    var kind=next
    if touch.hud.vip.active: kind="phone"
    elif touch.hud.funds.opened: kind="wallet"
    elif body and body.player and body.player.pause_menu.visible: kind="pause"
    elif body and body.player and body.player.buy_menu_active: kind="buy"
    place_screen(kind)
    if state!=next:
        on_mode(next)
        print("SPVR mode ",state," | avatar=",body!=null," camera=",cam!=null)
    var size=get_tree().root.get_visible_rect().size
    if size.x>0:
        var dims=Vector2(1.65,1.65*size.y/size.x)
        if panel.mesh.size!=dims: panel.mesh.size=dims
    if not in_world:
        annotations.update(null,head,false)
        ammo.update(null,head,false)
        restore_camera()
        head.cull_mask=1<<19
        origin.global_transform=Transform3D(Basis.IDENTITY,Vector3(0,10000,0))
        hands.tick(dt,self)
        return
    var calibrate=not centered or Input.is_key_pressed(KEY_F9)
    center_position(head.position,calibrate)
    if is_instance_valid(masked) and masked!=cam: restore_camera()
    if not is_instance_valid(masked):
        masked=cam
        restore_layer=cam.get_cull_mask_value(20)
        cam.set_cull_mask_value(20,false)
    head.cull_mask=cam.cull_mask | (1<<19)
    head.near=0.035
    head.far=cam.far
    head.environment=cam.environment
    var anchor=cam.global_transform.orthonormalized()
    if body:
        # Desktop ADS lerps eyespoint toward the weapon. Never feed that
        # displacement back into the XR origin and tracked weapon pose.
        if body.alive and not body.is_ragdoll and is_instance_valid(body.head):
            anchor.origin=stable_eye(body,eye_anchor(body,cam),dt)
        else:
            melee_actor=0
        anchor.basis=heading.update(body,head.transform.basis,dt,calibrate,not touch.inventory and head.transform.is_finite())
    origin.global_transform=anchor.translated_local(-base)
    annotations.update(cam,head,not panel.visible and body!=null,body)
    ammo.update(body,head,not panel.visible)
    hands.tick(dt,self)
