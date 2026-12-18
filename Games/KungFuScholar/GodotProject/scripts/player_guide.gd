extends Control

const INK := Color("#133d38")
const RED := Color("#9b331e")
const PAPER := Color("#ffedc7")
const PRIVACY := """《功夫学家》隐私说明    ·    2026 年 12 月 17 日
本游戏可离线游玩，无需注册。游戏不会向开发者或第三方发送
玩家信息，不接入广告和行为分析，也不使用相机、相册或麦克风。

游戏在本机保存关卡进度、答题复习记录、收藏、成绩和声音设置，
用于续玩和回顾，另保留一份旧档。删除应用及其数据可清除本机
记录。系统备份和设备诊断由设备的系统设置管理。"""
const CREDITS := """功夫学家    ·    入山篇
小砚受托送信。推圆盘移动，点小人跳跃，空中点拳飞渡。
地面出拳能反弹金球，踩面具弹起，碰青色风珠可再飞拳。
先取云铃能二段跳，先取水铃能发气刃。八滴露水补一心。
点卷轴补诗蓄力。暂停后可回渡口。旧关请选「竹影三试」。

画面与声音    竹林练功场、竹径小调、林间风声
中文字体    Ma Shan Zheng    ·    SIL Open Font License 1.1
游戏引擎    Godot Engine    ·    MIT License
诗作节选    王之涣、孟浩然、李白、柳宗元、李绅、王维"""

var tabs: Array[Button] = []
var copy := RichTextLabel.new()
var _active := -1
var _touch := -1
var _target := -1
var _last_y := 0.0

func _ready():
    hide()
    size = Vector2(894, 458)
    mouse_filter = MOUSE_FILTER_STOP
    var paper := ColorRect.new()
    paper.position = Vector2(16, 16)
    paper.size = size - Vector2(32, 32)
    paper.color = PAPER
    add_child(paper)
    for i in 4:
        var tab := Button.new()
        tab.size = Vector2(184, 64)
        tab.position = Vector2(49 + 205*i, 33)
        tab.text = ["隐私说明", "游戏介绍", "许可声明", "返回"][i]
        tab.focus_mode = FOCUS_NONE
        tab.add_theme_font_size_override("font_size", 28)
        for state in ["normal", "hover", "pressed"]:
            var style := StyleBoxFlat.new()
            style.set_corner_radius_all(13)
            tab.add_theme_stylebox_override(state, style)
            tab.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", PAPER)
        tab.pressed.connect(select.bind(i))
        add_child(tab)
        tabs.append(tab)
    copy.position = Vector2(52, 117)
    copy.size = Vector2(792, 303)
    copy.add_theme_color_override("default_color", INK)
    copy.add_theme_constant_override("line_separation", 5)
    copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(copy)

func _licenses() -> String:
    var text := "Godot Engine\n" + Engine.get_license_text()
    text += "\n\nMa Shan Zheng\n" + FileAccess.get_file_as_string("res://assets/fonts/OFL.txt")
    var notices := Engine.get_license_info()
    for component in Engine.get_copyright_info():
        text += "\n\n" + component.name
        for part in component.parts:
            text += "\n" + "\n".join(part.copyright) + "\n" + part.license
    for key in notices:
        text += "\n\n" + key + "\n" + notices[key]
    return text

func select(index: int):
    _touch = -1
    _active = index
    if index == 3:
        hide()
        copy.text = ""
        return
    show()
    for i in tabs.size():
        for state in ["normal", "hover", "pressed"]:
            tabs[i].get_theme_stylebox(state).bg_color = RED if i == index else INK
    if index == 2:
        copy.add_theme_font_override("normal_font", ThemeDB.fallback_font)
    else:
        copy.remove_theme_font_override("normal_font")
    copy.add_theme_font_size_override("normal_font_size", 21 if index == 2 else 24)
    copy.text = _licenses() if index == 2 else (PRIVACY if index == 0 else CREDITS)
    copy.get_v_scroll_bar().value = 0

func handle(event: InputEvent):
    if event is InputEventKey and event.pressed:
        if event.keycode in [KEY_ESCAPE, KEY_I]:
            select(3)
        elif event.keycode in [KEY_1, KEY_2, KEY_3]:
            select(event.keycode - KEY_1)
        elif event.keycode in [KEY_UP, KEY_DOWN]:
            copy.get_v_scroll_bar().value += 72 if event.keycode == KEY_DOWN else -72
    elif event is InputEventScreenTouch:
        if event.pressed and _touch < 0:
            _touch = event.index
            _target = -1
            _last_y = event.position.y
            for i in tabs.size():
                if tabs[i].get_global_rect().has_point(event.position):
                    _target = i
        elif not event.pressed and _touch == event.index:
            _touch = -1
            if not event.canceled and _target >= 0 and tabs[_target].get_global_rect().has_point(event.position):
                select(_target)
    elif event is InputEventScreenDrag and event.index == _touch and _target < 0:
        copy.get_v_scroll_bar().value += (_last_y - event.position.y) / get_global_transform().get_scale().y
        _last_y = event.position.y
    else:
        return
    get_viewport().set_input_as_handled()
