extends Node
# Short synthetic UI and impact sounds. Reuse a small pool even during splash attacks.
var clips = {}
var channels = []
var next = 0

func _ready():
	for i in 5:
		var player = AudioStreamPlayer.new()
		add_child(player)
		channels.append(player)
	for row in [["place",470,880,0.11],["throw",780,380,0.07],["skill",600,1500,0.32],
			["hurt",240,80,0.22],["pop",350,760,0.10],["start",430,760,0.2],["win",660,990,0.38]]:
		var clip = AudioStreamWAV.new()
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = 22050
		var data = PackedByteArray()
		var samples = int(clip.mix_rate*row[3])
		data.resize(samples*2)
		var angle = 0.0
		for i in samples:
			var t = i/float(samples)
			angle += TAU*lerpf(row[1],row[2],t)/clip.mix_rate
			data.encode_s16(i*2,int(4300*sin(angle)*minf(t*40,1.0)*(1-t)*(1-t)))
		clip.data = data
		clips[row[0]] = clip

func play_cue(cue):
	if DisplayServer.get_name() == "headless":
		return
	var player = channels[next]
	player.stream = clips[cue]
	player.play()
	next = (next+1)%channels.size()
