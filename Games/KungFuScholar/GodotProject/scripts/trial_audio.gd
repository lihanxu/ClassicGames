extends Node

# Short, synthesized wood taps, chimes and a closing cadence. No external samples.
const RATE := 22050
var muted := false
var clips := {}
var channels: Array[AudioStreamPlayer] = []
var cursor := 0
var quiet := false
var score: AudioStreamPlayer
var breeze: AudioStreamPlayer
var music_on := true
var wind_on := true

func _ready() -> void:
    process_mode = PROCESS_MODE_ALWAYS
    quiet = DisplayServer.get_name() == "headless" or has_node("/root/KFSAuto")
    muted = get_tree().get_meta("trial_muted", false)
    score = _bed(preload("res://assets/audio/hill_path.wav"), -17)
    breeze = _bed(preload("res://assets/audio/breeze.wav"), -23)
    for i in 5:
        var voice := AudioStreamPlayer.new()
        voice.volume_db = -10
        add_child(voice)
        channels.append(voice)
    clips.hit = _make([184], 0.16, -80)
    clips.hurt = _make([197,147], 0.15, -72)
    clips.jump = _make([290], 0.18, 340)
    clips.seal = _make([784,1175], 0.15)
    clips.charge = _make([523,659,784], 0.16)
    clips.warning = _make([330,330], 0.19, -45)
    clips.wave = _make([128], 0.38, -80)
    clips.bell = _make([1175, 1568], 0.46)
    clips.clear = _make([392,523,659,784,1047], 0.19)

func _bed(track: AudioStreamWAV, gain: float) -> AudioStreamPlayer:
    var voice := AudioStreamPlayer.new()
    track.loop_mode = AudioStreamWAV.LOOP_FORWARD
    track.loop_end = roundi(track.get_length() * track.mix_rate)
    voice.volume_db = gain
    voice.stream = track
    add_child(voice)
    return voice

func mix(music: bool, wind: bool):
    music_on = music
    wind_on = wind
    for voice in [score, breeze]:
        var enabled: bool = music_on if voice == score else wind_on
        if quiet or muted or not enabled:
            voice.stop()
        elif not voice.playing:
            voice.play()

func _make(notes: Array, duration: float, slide := 0.0) -> AudioStreamWAV:
    var sound := AudioStreamWAV.new()
    sound.format = AudioStreamWAV.FORMAT_16_BITS
    sound.mix_rate = RATE
    var frames := int(RATE * duration)
    var data := PackedByteArray()
    data.resize(frames * notes.size() * 2)
    for n in notes.size():
        for j in frames:
            var t := j / float(RATE)
            var phase := TAU*t*(float(notes[n]) + slide*t/(2*duration))
            var envelope := minf(1,t*260)*exp(-4*t/duration)*minf(1,(duration-t)*160)
            var sample := sin(phase) + 0.28*sin(2.01*phase) + 0.15*sin(3.1*phase)
            data.encode_s16((n*frames+j)*2, int(19000*sample*envelope))
    sound.data = data
    return sound

func play(cue: String) -> void:
    if quiet or muted:
        return
    var voice := channels[cursor]
    cursor = (cursor+1) % channels.size()
    voice.stream = clips[cue]
    voice.play()

func toggle() -> void:
    muted = not muted
    get_tree().set_meta("trial_muted", muted)
    mix(music_on, wind_on)
    for voice in channels:
        voice.stop()
    play("seal")
