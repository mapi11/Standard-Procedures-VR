extends RefCounted

# Full clip-space quads cover both eyes regardless of the headset projection.
const BASE = """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform float amount;
void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
"""
const BLACK = """
void fragment() {
    ALBEDO = vec3(0.0);
    ALPHA = amount;
}
"""
const SHARP = """
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float radius;
uniform float dizzy;
void fragment() {
    vec2 step_uv = vec2(max(radius, 3.0 * dizzy)) / VIEWPORT_SIZE;
    vec3 center = textureLod(scene, SCREEN_UV, 0.0).rgb;
    vec3 neighbors = vec3(0.0);
    for (int i = -1; i <= 1; i++) {
        vec2 shift = step_uv * vec2(float(i), 1.0);
        neighbors += textureLod(scene, SCREEN_UV + shift, 0.0).rgb;
        neighbors += textureLod(scene, SCREEN_UV - shift, 0.0).rgb;
    }
    float edge = smoothstep(0.12, 0.55, length(SCREEN_UV - vec2(0.5)));
    vec3 crisp = max(vec3(0.0), center + (center - neighbors / 6.0) * (0.7 * amount));
    ALBEDO = mix(crisp, neighbors / 6.0, dizzy * (0.15 + 0.7 * edge));
    ALPHA = 1.0;
}
"""

var blackout
var sharp

func plane(head,fragment,priority):
    var quad=MeshInstance3D.new()
    quad.mesh=QuadMesh.new()
    quad.mesh.size=Vector2(2,2)
    quad.layers=1<<19
    quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    quad.ignore_occlusion_culling=true
    quad.extra_cull_margin=10.0
    var mat=ShaderMaterial.new()
    mat.shader=Shader.new()
    mat.shader.code=BASE+fragment
    mat.render_priority=priority
    quad.material_override=mat
    quad.hide()
    head.add_child(quad)
    quad.position.z=-0.5
    return quad

func setup(head):
    # Draw after normal world transparency (0), before VR annotations (3) and HUD.
    sharp=plane(head,SHARP,-128)
    blackout=plane(head,BLACK,1)

func update(body):
    var ui=body.user_interface if is_instance_valid(body) and body.alive else null
    if not is_instance_valid(ui):
        blackout.hide()
        sharp.hide()
        return
    var alpha=clampf(ui.consciousness_overlay.color.a,0.0,1.0)
    blackout.visible=alpha>0.0
    if blackout.visible: blackout.material_override.set_shader_parameter("amount",alpha)
    var source=ui.resistance_overlay.material
    var strength=clampf(-float(source.get_shader_parameter("blur_sharp")),0.0,5.0)
    if not ui.resistance_canvas.visible: strength=0.0
    var dizzy=clampf(body.dizziness,0.0,1.0)
    sharp.visible=alpha<1.0 and (strength>0.0 or dizzy>0.01)
    if sharp.visible:
        sharp.material_override.set_shader_parameter("dizzy",dizzy)
        sharp.material_override.set_shader_parameter("amount",strength)
        sharp.material_override.set_shader_parameter("radius",source.get_shader_parameter("pixel"))
