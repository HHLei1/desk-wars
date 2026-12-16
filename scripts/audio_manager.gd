extends Node

const SOUNDS := {
	"pencil":[980,110,0.10,0.52],"stapler":[230,45,0.27,0.72],
	"snip":[4400,1150,0.16,0.6],"reload":[230,880,0.36,0.36],
	"hurt":[160,45,0.28,0.25],"crit":[1710,1550,0.19,0.02],
	"poof":[480,90,0.22,0.88],"skill":[230,1300,0.42,0.03],
	"clear":[523,523,0.82,0.0],"alert":[520,970,0.43,0.02],
	"bounce":[155,1480,.31,.024],
	"click":[1200,550,0.05,0.2]
}
var sounds := {}
var pool: Array[AudioStreamPlayer] = []
var index := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for id: String in SOUNDS:
		var path := "res://assets/audio/"+id+".wav"
		sounds[id] = load(path) if ResourceLoader.exists(path) else synth(SOUNDS[id])
	for i in 16:
		var speaker := AudioStreamPlayer.new()
		add_child(speaker)
		pool.append(speaker)
	volume(GameState.volume)

func volume(amount: float) -> void:
	GameState.volume = amount
	for speaker in pool:
		speaker.volume_db = linear_to_db(maxf(0.00001,amount*0.52))

func play(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var speaker := pool[index]
	index = (index+1)%pool.size()
	speaker.stream = sounds[id]
	speaker.play()

func synth(params: Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var bytes := PackedByteArray()
	var count := int(wav.mix_rate*params[2])
	bytes.resize(count*2)
	var phase := 0.0
	for i in count:
		var t := float(i)/count
		phase += TAU*lerpf(params[0],params[1],t)/wav.mix_rate
		var sample := lerpf(sin(phase),randf_range(-1,1),params[3])
		if params[0] == 523:
			sample = (sin(phase)+sin(phase*1.25)+sin(phase*1.5))/3
		if params[0] in [230,4400] and params[3] > 0.1 and t < 0.48:
			sample *= 0.06 if t > 0.18 else 1.0
		bytes.encode_s16(i*2,int(sample*27000*(1-t)*(1-t)))
	wav.data = bytes
	return wav
