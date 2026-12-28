"""Original evening station pixel layers, painted at 480x270. Run with Pillow."""
from pathlib import Path
from random import Random
from math import sin, cos, pi, hypot
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'games/pixel-atelier/mail/assets'
OUT.mkdir(parents=True, exist_ok=True)
rng = Random(41)
pick, roll = rng.choice, rng.randint
ink = '11172e'
gold = 'ffdb84'
ivory = 'fff2c8'


def layer(w=480, h=270):
    global canvas, d
    canvas = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(canvas)


def rect(x, y, w, h, color):
    if w > 0 and h > 0:
        d.rectangle([x, y, x+w-1, y+h-1], '#' + color)


def line(x, y, u, v, color, width=1):
    d.line((x, y, u, v), '#' + color, width)


def disk(x, y, r, color):
    d.ellipse([x-r, y-r, x+r, y+r], '#' + color)


def poly(points, color):
    d.polygon(points, '#' + color)


def save(name):
    canvas.save(OUT / (name + '.png'), optimize=True)
    return canvas


def glow(x, y, r, rgb):
    halo = Image.new('RGBA', canvas.size)
    g = ImageDraw.Draw(halo)
    for rad in range(r, 0, -1):
        g.ellipse((x-rad,y-rad,x+rad,y+rad), (*rgb, round(172*(1-rad/r)**2)))
    canvas.alpha_composite(halo)


def pine(x, base, height, shade):
    rect(x, base-height, 1, height, shade)
    for i in range(4, height-2, 3):
        w = int(i * 0.22)
        y = base-height+i
        poly([(x-w, y), (x, y-6), (x+w, y)], shade)
        line(x-w-1,y+1,x+w,y-1,shade)


layer()
# Layered cloud inversions and distant lights along the water.
sky = ['171b45','222453','2b2b61','343572','44407d','544787','6a508e','815b95',
       'a26597','c97191','e98590','fb9b8b','ffb68c','ffd194','ffe4ac']
for y in range(147):
    rect(0,y,480,1,sky[min(len(sky)-1, int(y/8.6))])
for _ in range(190):
    x, y = roll(0,479),roll(0,81)
    rect(x,y,1,1,pick(['fffad2','7f82af','bb93c0']))
    if roll(1,15) == 1:
        line(x-1,y,x+1,y,'fff1df')
        line(x,y-2,x,y+2,'fff1df')
glow(299,67,55,(255,163,109))
disk(299,67,24,'ffdc9f')
disk(299,66,22,ivory)
for _ in range(32):
    x,y = roll(-50,480),roll(51,119)
    tone = int(y/8.6)
    for j in range(5):
        l, w = roll(-18,18),roll(15,63)
        rect(x+l,y+j,w,2,sky[tone-2])
        if j == 4:
            rect(x+l+6,y+j+1,w-2,1,sky[min(14,tone+1)])
for x,y,w in [(258,74,35),(292,79,42),(305,81,22),(277,83,17)]:
    rect(x,y,w,1,'f2a193')
for k,(base, shade, light) in enumerate([(111,'915c87','c47894'),(124,'584b79','93628a'),(133,'353660','615181')]):
    prev = base
    for x in range(480):
        height = base+int(7*sin(x*.044+k*1.5)+4*cos(x*.08)+3*sin(x*.12+k)+1.7*sin(x*.31)) + roll(-1,1)
        rect(x,height,1,155-height,shade)
        if prev <= height:
            rect(x,height,1,roll(1,4),light)
        prev = height
for x in range(0,480,5):
    y = roll(128,139)
    rect(x,y,6,144-y,'39365b')
    poly([(x-1,y),(x+3,y-3),(x+7,y)],'292951')
    rect(x+1,y+2,2,1,pick([gold,'ff9372','5c5481']))
    if x % 55 == 0:
        rect(x+2,y-5,2,4,'302958')
rect(0,143,480,38,'61476a')
for _ in range(700):
    x, y = roll(0,479), roll(143,181)
    rect(x,y,roll(1,12),1,pick(['9a6386','82587a','423964','644567']))
    rect(299+roll(-25,25),y,roll(1,8),1,pick(['feb481','da8179','a56584']))
for x in range(0,480,3):
    if x < 176 or x > 321:
        pine(x,170,int(roll(19,45)+abs(x-240)*.1),'252444')
sky_layer = save("distance")

layer()
# Power lines sag between stations.
for x,y,u,v in [(0,26,153,78),(153,78,399,56),(0,8,153,71),(153,71,399,49),(399,49,480,32)]:
    for i in range(u-x):
        t=i/(u-x)
        rect(x+i, round(y+(v-y)*t+16*sin(t*pi)),1,2,'2c203c')
for x,y in [(153,70),(399,49)]:
    rect(x-2,y-5,5,111,'30233e')
    rect(x-2,y-5,1,111,'976078')
    for offset in [0,8]:
        rect(x-10,y+offset,21,2,'30233e')
        for dx in [-8,8]:
            rect(x+dx,y+offset-3,2,4,ink)
for y in [159,166,176]:
    rect(0,y,480,4,ink)
    rect(0,y,480,1,'b17779')
for x in range(0,480,14):
    rect(x,160,4,16,'39283a')
    rect(x,160,1,16,'985356')
tracks = save("tracks")

layer(260,114)
# Vermilion electric post van. Half-lit rivets, a warm observation cabin and bogies.
for x in [33,65,179,212]:
    disk(x,101,12,ink)
    disk(x,101,7,'464058')
    disk(x,101,3,'221e34')
rect(19,92,241,11,ink)
rect(23,95,237,4,'452c3b')
poly([(5,93),(4,44),(12,23),(20,19),(259,19),(259,100),(13,100)],ink)
poly([(7,88),(7,46),(14,29),(259,29),(259,90)],'8a2941')
poly([(9,71),(9,45),(16,31),(259,31),(259,65)],'cf4746')
rect(8,58,252,7,'ffbd75')
rect(8,65,252,2,'6c2540')
rect(8,67,252,13,'b83d44')
rect(7,81,253,3,'531f38')
rect(9,86,251,1,'e16449')
for x in [14,52,83,114,145,176,207,238]:
    w = 31 if x == 14 else 24
    rect(x-2,32,w+4,26,'732337')
    rect(x,33,w,23,'211b33')
    rect(x+2,35,w-4,18,'f58443')
    rect(x+2,38,w-4,13,'ffca64')
    rect(x+3,38,w-6,3,'ffe59b')
    rect(x+3,47,w-6,4,'dd643e')
    rect(x+9,35,2,19,'492336')
    rect(x,55,w,1,'f67957')
    rect(x+2,71,2,1,'ff9970')
    if x in (114,176,207):
        disk(x+15,44,3,'512639')
        rect(x+11,48,9,5,'512639')
        rect(x+12,44,2,1,gold)
    glow(x+8,42,21,(255,159,48))
rect(47,30,2,60,'66203e')
rect(78,30,2,60,'63223a')
rect(70,60,5,2,'553345')
for x in range(13,259,9):
    rect(x,89,2,1,'aa4e53')
    rect(x,28,2,1,'ffc480')
rect(16,22,244,6,'53334a')
rect(22,20,238,3,'997078')
rect(24,20,236,1,'f5aa7b')
rect(71,15,32,5,ink)
rect(75,13,22,3,'624056')
for x,y,u,v in [(123,19,147,6),(147,6,132,0),(134,1,160,1)]:
    line(x,y,u,v,ink,2)
rect(0,92,26,6,'1d1933')
rect(0,93,15,1,'ab5550')
rect(11,69,14,9,'4a2236')
disk(16,73,4,'ffc668')
disk(16,73,3,'fff9c4')
glow(16,73,30,(255,176,53))
rect(104,66,21,12,'ffd887')
line(104,66,114,73,'b13c42')
line(114,73,124,66,'b13c42')
train = save("train")

layer()
# Platform, broken paving, safety line, overhanging canopy.
rect(0,176,480,94,'161c36')
rect(0,176,480,5,'ed995f')
for y in range(182,270,9):
    rect(0,y+1,480,8,pick(['41334c','4e374f','362d46']))
    for x in range((y%7)*-6,480,32):
        line(x,y,x-4,y+8,ink)
        rect(x+2,y+1,28,1,'81505b')
        rect(x+roll(3,17),y+roll(3,7),roll(2,9),1,'5e4051')
for x in range(0,480,5):
    rect(x,178,2,2,'8f564b')
for _ in range(85):
    rect(roll(0,479),roll(182,245),roll(2,23),1,pick(['8a5055','50344c','342842']))
rect(0,0,480,8,ink)
for x in range(0,480,9):
    rect(x,7,7,2,'443144')
rect(0,0,75,192,ink)
for x in [4,19,34,49,64]:
    rect(x,15,12,163,'35263a')
    rect(x,17,1,161,'784051')
for x in [8,29,50]:
    rect(x,74,18,50,'bf5f43')
    rect(x+1,75,16,29,'ffb453')
    rect(x+3,75,10,26,'fed986')
    for y in [80,99,110]:
        rect(x,y,18,3,'482337')
    rect(x+9,74,2,50,'492436')
rect(0,127,80,6,ink)
rect(0,127,80,1,'fd9654')
for x in [74,458]:
    rect(x,21,10,168,'1e1830')
    rect(x,35,2,147,'7a4449')
    rect(x+8,35,1,146,'bd6f55')
    for y in [28,46,154,179,188]:
        rect(x-3,y,16,5,ink)
        rect(x-3,y,16,1,'a45c52')
    for sign in [-1,1]:
        line(x+4,57,x+4+sign*36,17,ink,5)
        line(x+4,58,x+4+sign*36,18,'643345')
rect(0,10,480,6,'38243a')
rect(0,16,480,3,'15182e')
for x in range(0,480,18):
    rect(x,13,4,12,ink)
    rect(x,22,4,1,'a95b46')
for x,y in [(126,46),(429,47)]:
    rect(x-1,14,3,y-10,ink)
    rect(x-6,y,13,17,ink)
    rect(x-4,y+1,9,13,'ff9f43')
    rect(x-3,y+3,7,9,'fff4b6')
    poly([(x-10,y),(x,y-7),(x+10,y)],ink)
    rect(x-8,y+15,17,2,'772e36')
    glow(x,y+8,43,(255,140,39))
for x in range(10,470,6):
    if x<111 or x>423:
        y = roll(203,227)
        for i in range(4):
            line(x,y+8,x+roll(-7,7),y-roll(3,10),pick(['172336','242a42','50415a']),2)
# Clock and gilded bench
rect(69,52,39,4,ink)
disk(105,74,21,ink)
disk(105,74,19,'964848')
disk(105,74,17,'42263d')
disk(105,74,15,'faca79')
for i in range(12):
    angle=i*pi/6
    rect(104+round(12*cos(angle)),73+round(12*sin(angle)),2,2,'6f3c36')
line(105,74,112,66,'2b2237',2)
line(105,74,97,71,'2b2237',2)
disk(105,74,2,'9b3935')
for x in [127,181]:
    rect(x,148,5,44,ink)
    rect(x-4,190,12,2,ink)
for y in [150,157,170]:
    rect(119,y,75,6,'301d32')
    rect(119,y,75,4,'924b3d')
    rect(119,y,75,1,'ef9650')
# Leather valise and brass clasp
rect(143,151,26,19,ink)
rect(150,147,12,6,ink)
rect(152,149,8,3,'ef9f61')
rect(144,153,24,15,'9e5639')
rect(144,153,24,4,'e59245')
for x in [148,162]:
    rect(x,152,2,17,'55273a')
    rect(x,157,3,3,gold)
# Letterbox
rect(366,134,33,59,ink)
rect(368,133,29,54,'8d283b')
rect(368,134,23,49,'c63c3e')
rect(370,134,2,48,'fc714b')
rect(363,130,39,6,ink)
rect(365,130,35,3,'de4b3e')
rect(372,126,21,4,'c33a3a')
rect(371,140,22,6,'471630')
rect(371,145,22,1,'ff9846')
rect(374,152,15,10,'ffe0aa')
line(374,152,381,157,'b44736')
line(381,157,388,152,'b44736')
rect(363,185,39,7,'391d33')
rect(363,185,39,2,'8a3438')
platform = save("platform")

# A postal uniform in four values with a bright scarf and satchel.
layer(56,68)
rect(13,60,36,4,'1b1730')
for x in [21,33]:
    rect(x,46,8,16,ink)
    rect(x+2,50,4,6,'373455')
    rect(x+5,58,6,4,ink)
    rect(x+4,58,4,1,'ba6353')
poly([(16,48),(20,26),(36,23),(44,46),(40,51),(19,51)],'101830')
poly([(19,47),(22,28),(34,26),(41,47),(36,48)],'35315a')
rect(31,30,5,17,'554676')
rect(34,38,2,2,gold)
rect(34,44,2,2,gold)
rect(17,9,24,20,ink)
rect(14,14,26,12,ink)
rect(16,12,19,13,'58304b')
rect(27,14,15,13,'d67758')
rect(31,14,12,11,'ffd193')
rect(38,17,2,4,ink)
rect(39,22,4,2,'f69569')
rect(24,13,10,6,'6c3445')
rect(31,13,5,4,'462639')
rect(25,16,5,7,'342039')
rect(24,20,5,4,'ef915d')
poly([(13,10),(16,4),(27,1),(41,4),(43,12),(35,14),(15,13)],ink)
poly([(15,9),(20,4),(31,3),(40,5),(41,10)],'45416b')
rect(16,10,25,2,'be4e42')
rect(28,12,20,3,ink)
rect(32,12,14,1,'f2aa64')
rect(35,6,4,4,gold)
rect(19,26,22,6,'842234')
rect(22,26,20,3,'f04439')
rect(34,26,7,1,'ff9961')
line(33,32,20,44,'ed9e4d',2)
rect(12,38,16,13,ink)
rect(13,39,14,10,'a34e35')
rect(13,39,14,5,'e58d3f')
rect(19,43,3,4,'ffcf74')
rect(36,33,6,11,'262747')
rect(38,40,6,4,'e78259')
rect(42,35,11,7,'ffdd99')
line(42,35,47,39,'ae543c')
line(47,39,52,35,'ae543c')
hero = save("post")
layer()
for img, pos in [(sky_layer,(0,0)),(tracks,(0,0)),(train,(259,62)),(platform,(0,0)),(hero,(205,131))]:
    canvas.alpha_composite(img,pos)
poly([(227,158),(195,149),(182,151),(193,154),(190,158),(206,156),(227,164)],'ed423c')
line(190,151,202,151,'ff9152')
save("cover")
