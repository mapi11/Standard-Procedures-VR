extends RefCounted

var file=ConfigFile.new()
var path=OS.get_executable_path().get_base_dir().path_join("SPVR.cfg")
var speed=1.0
var adaptive=true
var rows=[]
var saved=true

func load_settings():
    var err=file.load(path)
    if err!=OK and err!=ERR_FILE_NOT_FOUND:
        saved=false
        return
    adaptive=file.get_value("hands","tracking_mode","adaptive")!="classic"
    var value=file.get_value("movement","turn_speed",1.0)
    if (value is float or value is int) and is_finite(float(value)):
        speed=clampf(float(value),0.25,2.0)
    if err==ERR_FILE_NOT_FOUND: save_settings()

func save_settings():
    file.set_value("hands","tracking_mode","adaptive" if adaptive else "classic")
    file.set_value("movement","turn_speed",speed)
    saved=file.save(path)==OK

func setup(tree):
    load_settings()
    tree.node_added.connect(track)
    for n in tree.root.find_children("vbox","VBoxContainer",true,false): track(n)

func track(n):
    if not n is VBoxContainer or n.name!="vbox": return
    if not str(n.get_path()).ends_with("/base_panel/HBoxContainer2/gameplay/vbox"): return
    install.call_deferred(n)

func install(box):
    if not is_instance_valid(box) or box.has_node("VRControls"): return
    var row=HBoxContainer.new()
    row.name="VRControls"
    box.add_child(row)
    for hands in [true,false]:
        var button=Button.new()
        button.name="Hands" if hands else "Turn"
        button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        button.add_theme_font_size_override("font_size",14)
        row.add_child(button)
        button.pressed.connect(change.bind(hands))
    rows.append(row)
    row.tree_exiting.connect(disconnect_row.bind(row),CONNECT_ONE_SHOT)
    refresh(row)

func disconnect_row(row):
    rows.erase(row)

func change(hands):
    if hands: adaptive=not adaptive
    else: speed=0.25 if speed>=2.0 else clampf(snappedf(speed,0.25)+0.25,0.25,2.0)
    save_settings()
    for row in rows: refresh(row)

func refresh(row):
    row.get_node("Hands").text="VR Hands: "+("C" if adaptive else "A")
    row.get_node("Turn").text="Turn: %d%%" % roundi(speed*100)
    for button in row.get_children():
        button.tooltip_text="Adaptive (C) / Classic (A)" if button.name=="Hands" else "VR turn speed (25% to 200%)"
        if not saved: button.tooltip_text+="\nCould not save SPVR.cfg"
