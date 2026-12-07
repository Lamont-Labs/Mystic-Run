extends RefCounted
## Original synthesized feedback. No sampled assets or runtime access.
static func voice(id:int) -> AudioStreamWAV:
	var rate:=22050
	var len:float=[.17,.19,.22,.30,.34][id]
	var samples:=PackedByteArray()
	samples.resize(int(rate*len)*2)
	var phase:=0.
	for i in range(samples.size()/2):
		var t:=float(i)/rate
		var f:float
		var amp:float
		match id:
			0:
				f=869.0 + 410*(t/len)
				amp=.28
			1:
				f=244.+ 320*(t/len)
				amp=.16
			2:
				f=144.+450*exp(-22*t)
				amp=.19
			3:
				f=360.+260*exp(-14*t)
				amp=.22
			_:
				f=100.0+290*exp(-18*t)
				amp=.22
		phase+=TAU*f/rate
		var env:=minf(1.,t*143.)*pow(1.-t/len,2.3)
		var v:=sin(phase)+.38*sin(phase*1.5)+.23*sin(phase*1.994)
		if id==2 or id==4: v+=.78*sin(i*2.941)*sin(i*1.718)
		samples.encode_s16(i*2,int(v*amp*env*23400))
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=rate
	wave.data=samples
	return wave
