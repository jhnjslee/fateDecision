extends RefCounted
# Low-resolution pitch and tiled grandstand, painted once per session.
static func create() -> Texture2D:
	var im=Image.create(540,258,false,Image.FORMAT_RGB8)
	var rng=RandomNumberGenerator.new()
	rng.seed=9123
	im.fill(Color("8acdf3"))
	for x in 540:
		var edge=absi(x-270)
		var horizon=47+int(pow(edge/270.0,12)*20)
		var cloud=int(8+4*sin(x*.09)+2*cos(x*.31))
		im.fill_rect(Rect2i(x,cloud,1,18),Color("e6f7fb"))
		for y in range(14,horizon):
			var h=horizon-y
			var arch=pow((x%17-8)/7.0,2)+pow((h-18)/8.0,2)<1 or (h<=18 and x%17 in range(2,15))
			var c=Color("343149") if arch else Color("907b70")
			if h in [1,2,3,27,28]:c=Color("d6bb97") if x%8 else Color("766365")
			if h in [4,26]:c=Color("59474c")
			if h in range(5,18):c=Color(["40506b","de5241","e9c38c","30417a","f9dcab","302439","347ec3"][rng.randi_range(0,6)])
			if h>28:c=Color("947d69") if x%6<4 and h<32 else Color("b7e2f6")
			im.set_pixel(x,y,c)
		for y in range(horizon,258):
			var tint=0.035*sin((x+y*.18)*.062)+rng.randf_range(-.019,.019)
			var grass=Color("458c36") if int((x-270.0)/(26+y*.042)+12)%2 else Color("519e3c")
			if y<horizon+6:grass=Color("295e2c")
			im.set_pixel(x,y,Color(grass.r+tint,grass.g+tint,grass.b+tint))
	for x in range(18,540,42):
		var cloth=Color("d23d39") if x%84==18 else Color("315eb5")
		if x%126==18:
			im.fill_rect(Rect2i(x-8,11,17,29),Color("50404b"))
			im.fill_rect(Rect2i(x-6,13,13,23),Color("c3a17e"))
			for j in 10:
				im.fill_rect(Rect2i(x-j,3+j,1+2*j,1),cloth)
				im.fill_rect(Rect2i(x-int(j/2.0),3+j,1+int(j/2.0),1),Color("ffdb94"))
			for j in [-4,0,4]:im.fill_rect(Rect2i(x+j,17,2,7),Color("352e40"))
		else:
			im.fill_rect(Rect2i(x-4,17,9,18),Color("ffcb60"))
			im.fill_rect(Rect2i(x-3,17,7,17),cloth)
			im.fill_rect(Rect2i(x-1,23,3,5),Color("ffde7d"))
		im.fill_rect(Rect2i(x,2,1,11),Color("4b3740"))
		im.fill_rect(Rect2i(x+1,2,8,4),cloth)
	return ImageTexture.create_from_image(im)
