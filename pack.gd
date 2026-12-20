extends RefCounted
const ArmState=preload("res://arm_state.gd")

var drag
var source
var item_at_press
var ghost: Label
var select_down=false

func setup(overlay):
    ghost=Label.new()
    ghost.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ghost.add_theme_color_override("font_color",Color.WHITE)
    ghost.add_theme_color_override("font_outline_color",Color.BLACK)
    ghost.add_theme_constant_override("outline_size",6)
    ghost.add_theme_font_size_override("font_size",19)
    ghost.hide()
    overlay.add_child(ghost)

func reset():
    drag=null
    source=null
    item_at_press=null
    select_down=false
    if is_instance_valid(ghost): ghost.hide()

func hands(inv):
    return [inv.inventory_item_capture_hand_l,inv.inventory_item_capture_hand_r]

func slots(inv):
    return [inv.inventory_item_capture_slot_1,inv.inventory_item_capture_slot_2,
        inv.inventory_item_capture_slot_3,inv.inventory_item_capture_slot_4]

func distance(node,cursor):
    return (node.get_global_transform_with_canvas().affine_inverse()*cursor).length()

func pick_icon(inv,cursor):
    var best=null
    var radius=43.0
    for icon in inv.inventory_item_container.get_children():
        if not is_instance_valid(icon.get("item")) or not icon.item.can_stow: continue
        if icon.settling or icon.travelling_home or icon.capture_master==icon: continue
        var d=distance(icon,cursor)
        if d<radius:
            radius=d
            best=icon
    if best: return best
    for cap in hands(inv)+slots(inv):
        var icon=cap.inventory_item
        if is_instance_valid(icon) and is_instance_valid(icon.item) and icon.item.can_stow and not icon.settling and distance(cap,cursor)<57:
            return icon
    return null

func destination(inv,cursor):
    var best=null
    var radius=74.0
    for cap in hands(inv)+slots(inv):
        var d=distance(cap,cursor)
        if d<radius:
            radius=d
            best=cap
    if best: return best
    var shape=inv.inventory_area.get_node_or_null("CollisionPolygon2D")
    if shape and Geometry2D.is_point_in_polygon(shape.get_global_transform_with_canvas().affine_inverse()*cursor,shape.polygon):
        return inv.inventory_area
    return null

func move_icon(body,icon,target):
    var inv=body.inventory
    if not is_instance_valid(icon) or not is_instance_valid(icon.item) or not is_instance_valid(target): return false
    if not inv.is_open or body.is_arrested or body.is_stunned or icon.settling or not icon.item.can_stow: return false
    var old=icon.capture_master
    if target==old or old==icon: return false
    if old and old.inventory_item!=icon: return false
    var hand=hands(inv)
    for i in 2:
        var arm=body.armL_manager if i==0 else body.armR_manager
        if (old==hand[i] or target==hand[i]) and not ArmState.available(arm): return false
        if old==hand[i] and arm.attached_item!=icon.item: return false
        if target==hand[i] and (arm.attached_item or hand[i].inventory_item): return false
    if target!=inv.inventory_area and target.inventory_item:
        var other=target.inventory_item
        if other.settling or not other.item or not other.item.can_stow: return false
        target.reject_item()
        target.clear_item()
    if old: old.clear_item()
    if target==inv.inventory_area:
        icon.capture(null)
        icon.send_home()
    else:
        icon.capture(target)
        target.set_item(icon)
    print("SPVR inventory ",icon.item.id," -> ",target.name)
    return true

func grip(body,index,cursor):
    if not body or not body.inventory or not body.inventory.is_open or drag: return
    var inv=body.inventory
    var hand=hands(inv)[index]
    if hand.inventory_item:
        move_icon(body,hand.inventory_item,inv.inventory_area)
    else:
        move_icon(body,pick_icon(inv,cursor),hand)

func update(body,cursor,select):
    if not body or not body.inventory or not body.inventory.is_open:
        reset()
        return
    var inv=body.inventory
    if select and not select_down:
        drag=pick_icon(inv,cursor)
        if drag:
            source=drag.capture_master
            item_at_press=drag.item
    select_down=select
    if not is_instance_valid(drag): 
        if ghost: ghost.hide()
        return
    if not is_instance_valid(item_at_press) or drag.item!=item_at_press or drag.capture_master!=source or drag.get_parent()!=inv.inventory_item_container:
        reset()
        return
    var dest=destination(inv,cursor)
    if not select:
        var moved=move_icon(body,drag,dest)
        reset()
        return moved
    var label=""
    if dest==inv.inventory_area: label="   →   Backpack"
    elif dest in hands(inv): label="   →   "+("Left hand" if dest==hands(inv)[0] else "Right hand")
    elif dest: label="   →   "+str(slots(inv).find(dest)+1)
    ghost.text=str(item_at_press.id)+label
    ghost.position=cursor+Vector2(12,-36)
    ghost.show()
