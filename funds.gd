extends RefCounted

const BAG=preload("res://objects/items/utility/mission/duffel_bag.gd")
const WALLET=preload("res://objects/items/utility/mission/wallet.gd")
const PAPERS=preload("res://objects/items/utility/mission/hostage_wallet.gd")
const ArmState=preload("res://arm_state.gd")
var opened=false
var inspecting=false
var combo_down=false
var back_down=false
var notice=""
var until=0
var wallet_id=0
const DOC=preload("res://interface/hostage_wallet/wallet_document.gd")
var drag_doc
var drag_offset=Vector2.ZERO
var press_at=Vector2.ZERO
var moved=false
var held=false
var last_doc=0
var last_tap=0

func cancel_drag():
    if is_instance_valid(drag_doc): drag_doc.toggle_select(false)
    drag_doc=null
    held=false
    last_doc=0

func hit_doc(container,cursor):
    # The last sibling is on top. Test its rotated rectangle in canvas space.
    var nearest=null
    var best=12.0
    for i in range(container.get_child_count()-1,-1,-1):
        var doc=container.get_child(i)
        if not doc is DOC or not doc.is_visible_in_tree() or doc.is_queued_for_deletion(): continue
        var local=doc.get_global_transform_with_canvas().affine_inverse()*cursor
        var gap=local.distance_to(local.clamp(Vector2.ZERO,doc.size))
        if gap==0: return doc
        if gap<best:
            best=gap
            nearest=doc
    return nearest

func drag_wallet(body,cursor,select):
    var arm=find_arm(body)
    var wallet=arm.attached_item if arm else null
    if not opened or inspecting or not wallet is PAPERS or wallet.get_instance_id()!=wallet_id or not wallet.contents_canvas.visible:
        cancel_drag()
        return
    var container=wallet.document_container
    var pos=container.get_global_transform_with_canvas().affine_inverse()*cursor
    if select and not held:
        drag_doc=hit_doc(container,cursor)
        if drag_doc:
            drag_offset=drag_doc.position-pos
            press_at=cursor
            moved=false
            drag_doc.move_to_front()
            drag_doc.trigger_sfx()
            drag_doc.toggle_select(true)
        else: last_doc=0
    held=select
    if not is_instance_valid(drag_doc): return
    if drag_doc.get_parent()!=container or drag_doc.is_queued_for_deletion():
        cancel_drag()
        return
    if cursor.distance_to(press_at)>8.0: moved=true
    if moved:
        var half=drag_doc.size*0.5
        drag_doc.position=(pos+drag_offset+half).clamp(Vector2.ZERO,container.size-Vector2.ONE)-half
    if select: return
    var doc=drag_doc
    drag_doc=null
    doc.toggle_select(false)
    doc.trigger_sfx()
    var now=Time.get_ticks_msec()
    if not moved and last_doc==doc.get_instance_id() and now-last_tap<320 and doc.theft_value>0:
        last_doc=0
        var event=InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_LEFT
        event.pressed=true
        event.double_click=true
        wallet.document_input(event,doc)
    else:
        last_doc=0 if moved else doc.get_instance_id()
        last_tap=now

func message(text):
    notice=text
    until=Time.get_ticks_msec()+1900

func find_arm(body):
    if not body or not body.alive: return null
    for side in [body.armR_manager,body.armL_manager]:
        if not side: continue
        var item=side.attached_item
        if item is BAG or item is WALLET or item is PAPERS: return side
    return null

func hint(body):
    var arm=find_arm(body)
    if not arm: return ""
    if Time.get_ticks_msec()<until: return notice
    var item=arm.attached_item
    if item is PAPERS: return "X + A   ·   Open wallet"
    if item is BAG:
        if body.team!=2: return "Only SMOG can access the cash"
        if not item.holding_up: return "Hold "+("LT" if arm==body.armL_manager else "RT")+"   ·   Open bag"
    elif item.owner_id!=body.get_node("/root/Network").steam_id: return "Not your wallet"
    if item.grabbing_in_progress: return ""
    var other=arm.other_arm.attached_item
    if other and not other.is_in_group("valuable"): return "Free your other hand"
    return "X + A   ·   "+("Deposit cash" if other else "Withdraw cash")

func update(touch,body,blocked,combo,b,inspect):
    var edge=combo and not combo_down
    var back=b and not back_down
    combo_down=combo
    back_down=b
    var arm=find_arm(body)
    var item=arm.attached_item if arm else null
    var id=item.get_instance_id() if item else 0
    if id!=wallet_id:
        cancel_drag()
        wallet_id=id
        until=0
    var shown=item is PAPERS and item.contents_canvas.visible
    opened=shown and not blocked
    if not opened and (held or last_doc): cancel_drag()
    if inspecting and (not opened or not inspect or back or edge):
        touch.click(false,MOUSE_BUTTON_RIGHT)
        inspecting=false
    if not arm or blocked: return false
    if opened:
        if back or edge:
            cancel_drag()
            if touch.pressed_ui: touch.click(false)
            item.mount_item.emit(arm,arm.other_arm)
            opened=false
        elif inspect and not inspecting and not held and not touch.pressed_ui:
            touch.click(true,MOUSE_BUTTON_RIGHT)
            inspecting=true
        return true
    if not edge or body.is_bound or body.is_arrested or body.is_stunned or body.is_ragdoll or body.frozen or body.consciousness<=0: return false
    var off=arm.other_arm
    if not ArmState.available(arm) or not ArmState.available(off):
        message("Wait for the action to finish")
        return false
    if item is PAPERS:
        item.mount_item.emit(arm,off)
        opened=item.contents_canvas.visible
        for label in item.contents_canvas.find_children("*","Label",true,false):
            if "LMB" in label.text:
                label.text="Trigger — Drag\nLeft Grip — Inspect\nDouble trigger press — Take\nB — Close"
        return opened
    transfer(body,arm)
    return false

func grip(arm,pos,palm):
    var main=arm.other_arm
    var item=main.attached_item
    if not (item is BAG or item is WALLET): return false
    if arm.attached_item and not arm.attached_item.is_in_group("valuable"): return false
    var radius=0.25 if item is BAG else 0.16
    if pos.distance_to(item.global_position)>radius or palm.distance_to(item.global_position)>radius+0.07: return false
    if ArmState.available(main) and ArmState.available(arm): transfer(arm.human,main)
    # A rejected deposit should never drop or throw the wad.
    return true

func transfer(body,arm):
    var item=arm.attached_item
    var off=arm.other_arm
    if item is BAG:
        if body.team!=2: return false
        if not item.holding_up:
            message("Hold the bag trigger and press X + A")
            return false
        if not off.attached_item and item.cash<item.cash_step_amount:
            message("Not enough cash in the bag")
            return false
    elif item.owner_id!=body.get_node("/root/Network").steam_id: return false
    if item.grabbing_in_progress or (off.attached_item and not off.attached_item.is_in_group("valuable")): return false
    item.mount_item.emit(arm,off)
    print("SPVR cash ",item.name," ",arm.direction," deposit=",off.attached_item!=null)
    return true
