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
    if item is PAPERS: return "X + A   ·   Открыть кошелёк"
    if item is BAG:
        if body.team!=2: return "Доступ к деньгам только у SMOG"
        if not item.holding_up: return "Удерживай "+("LT" if arm==body.armL_manager else "RT")+"   ·   Открыть сумку"
    elif item.owner_id!=body.get_node("/root/Network").steam_id: return "Чужой кошелёк"
    if item.grabbing_in_progress: return ""
    var other=arm.other_arm.attached_item
    if other and not other.is_in_group("valuable"): return "Освободи вторую руку"
    return "X + A   ·   "+("Положить деньги" if other else "Достать деньги")

func update(touch,body,blocked,combo,b,inspect):
    var edge=combo and not combo_down
    var back=b and not back_down
    combo_down=combo
    back_down=b
    var arm=find_arm(body)
    var item=arm.attached_item if arm else null
    var id=item.get_instance_id() if item else 0
    if id!=wallet_id:
        wallet_id=id
        until=0
    var shown=item is PAPERS and item.contents_canvas.visible
    opened=shown and not blocked
    if inspecting and (not opened or not inspect or back or edge):
        touch.click(false,MOUSE_BUTTON_RIGHT)
        inspecting=false
    if not arm or blocked: return false
    if opened:
        if back or edge:
            if touch.pressed_ui: touch.click(false)
            item.mount_item.emit(arm,arm.other_arm)
            opened=false
        elif inspect and not inspecting and not touch.pressed_ui:
            touch.click(true,MOUSE_BUTTON_RIGHT)
            inspecting=true
        return true
    if not edge or body.is_bound or body.is_arrested or body.is_stunned or body.is_ragdoll or body.frozen or body.consciousness<=0: return false
    var off=arm.other_arm
    if not ArmState.available(arm) or not ArmState.available(off):
        message("Дождись завершения действия")
        return false
    if item is PAPERS:
        item.mount_item.emit(arm,off)
        opened=item.contents_canvas.visible
        for label in item.contents_canvas.find_children("*","Label",true,false):
            if "LMB" in label.text:
                label.text="RT — переместить\nLT — рассмотреть\nRT дважды — забрать\nB — закрыть"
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
            message("Удерживай триггер сумки и нажми X + A")
            return false
        if not off.attached_item and item.cash<item.cash_step_amount:
            message("В сумке недостаточно денег")
            return false
    elif item.owner_id!=body.get_node("/root/Network").steam_id: return false
    if item.grabbing_in_progress or (off.attached_item and not off.attached_item.is_in_group("valuable")): return false
    item.mount_item.emit(arm,off)
    print("SPVR cash ",item.name," ",arm.direction," deposit=",off.attached_item!=null)
    return true
