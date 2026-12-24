extends Control
const ART = preload("res://fate_preview/art/events.png")
const CARDS = preload("res://fate_preview/art/cards.png")
const COVER = preload("res://fate_preview/art/title.png")
const GOLD = Color("efd198")
const PAPER = Color("efe6d1")
const MINT = Color("92dfcf")
const SAVE = "user://fate_preview_day1.cfg"
const TIMES = ["아침","오후","저녁","밤"]
const EVENTS = ["사형 전 점호","떨어진 열쇠","간수의 졸음","탈옥 준비","숨겨진 열쇠","빈 시간"]
const CARDS_NAME = ["시간 왜곡","운명의 충돌","운명의 보호","예지","존재 소멸"]
const DESC = ["인접 사건 교환","두 사건 결합","피해 3 감소","내일의 단서 확인","일반 사건 삭제"]
const COST = [1,2,1,1,3]
var order = [0,1,2,3]
var spent = []
var ink = 3
var selected = -1
var first = -1
var ui: Control
var cfg = ConfigFile.new()
var page = ""
var speed = 1
var turn = 0

func _ready():
 resized.connect(fit_preview)
 fit_preview()
 var font = SystemFont.new()
 font.font_names = PackedStringArray(["Malgun Gothic","Apple SD Gothic Neo","Noto Sans CJK KR","Noto Sans KR","Arial"])
 theme = Theme.new()
 theme.default_font = font
 cfg.load(SAVE)
 speed = cfg.get_value("options","speed",1)
 home()

func place(node,x,y,w,h):
 ui.add_child(node)
 node.position = Vector2(x,y)
 node.size = Vector2(w,h)
 return node

func rect(x,y,w,h,c):
 var r = ColorRect.new()
 r.color = Color(c)
 r.mouse_filter = Control.MOUSE_FILTER_IGNORE
 place(r,x,y,w,h)

func txt(s,x,y,w,h,n=19,c=PAPER,center=false):
 var l = Label.new()
 l.text = s
 l.add_theme_font_size_override("font_size",n)
 l.add_theme_color_override("font_color",c)
 l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
 l.mouse_filter = Control.MOUSE_FILTER_IGNORE
 return place(l,x,y,w,h)

func btn(s,x,y,w,h,action,hot=false):
 var b = Button.new()
 b.text = s
 b.add_theme_font_size_override("font_size",18)
 for state in ["normal","hover","pressed","focus"]:
  var style = StyleBoxFlat.new()
  style.bg_color = Color("e3be80") if hot else Color("182322ef")
  style.border_color = GOLD if state!="normal" or hot else Color("91724b")
  style.set_border_width_all(1 if state=="normal" else 3)
  b.add_theme_stylebox_override(state,style)
  b.add_theme_color_override("font_"+state+"_color",Color("221c16") if hot else PAPER)
 b.add_theme_color_override("font_color",Color("221c16") if hot else PAPER)
 b.pressed.connect(action)
 return place(b,x,y,w,h)

func pic(tex,region,x,y,w,h):
 var a = AtlasTexture.new()
 a.atlas = tex
 a.region = region
 var r = TextureRect.new()
 r.texture = a
 r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 r.mouse_filter = Control.MOUSE_FILTER_IGNORE
 place(r,x,y,w,h)

func scene_art(t,x,y,w,h):
 if t>=4:
  pic(COVER,Rect2(918 if t==4 else 0,0,750,600),x,y,w,h)
 else:
  pic(ART,Rect2(768*(t%2)+2,512*floori(t/2.0)+2,764,508),x,y,w,h)

func clear(title=""):
 turn+=1
 if ui:
  remove_child(ui)
  ui.queue_free()
 ui=Control.new()
 add_child(ui)
 ui.size=Vector2(1280,720)
 $Title.visible=title==""
 if title!="":
  rect(0,0,1280,720,"091313ed")
  txt("FATE EDITOR     /     DAY 01",45,18,380,38,18,GOLD)
  txt(title,340,12,600,48,26,PAPER,true)
  btn("메인으로",1100,15,135,40,home)
  rect(45,68,1190,1,"806743")

func store_state(where):
 page=where
 cfg.set_value("run","stage",where)
 cfg.set_value("run","order",order.duplicate())
 cfg.set_value("run","spent",spent.duplicate())
 cfg.set_value("run","ink",ink)
 cfg.save(SAVE)

func home():
 clear()
 txt("운  명    편  집  자",92,105,480,40,23,GOLD)
 txt("내일 아침, 한 남자가 처형된다.\n그의 오늘을 바꿀 잉크는 세 방울뿐이다.",93,245,620,72,21)
 btn("새 게임",92,345,298,52,characters,true)
 btn("이어하기",92,408,298,52,resume_game).disabled=not cfg.has_section("run")
 btn("운명 카드 테스트",92,471,298,52,start.bind("edit"))
 btn("네 컷부터 테스트",92,534,298,52,start.bind("watch"))
 btn("설정 및 조작법",92,597,298,52,settings)

func settings():
 clear("설정 및 조작법")
 txt("네 컷을 읽고 운명을 받아들이거나 편집하세요.\n손패에서 운명 카드를 고른 뒤 강조된 사건을 선택하세요.\n시간 왜곡과 운명의 충돌은 오후와 저녁 사건을 차례로 누릅니다.\n변경 확정 시에만 잉크가 소모됩니다. 미리보기는 무료입니다.",160,140,1000,190,23)
 txt("장면 재생 속도",160,390,600,44,22,GOLD)
 for i in range(3):
  var rate=1<<i
  btn("× "+str(rate),160+i*164,455,145,50,set_speed.bind(rate),rate==speed)
 btn("돌아가기",160,570,220,52,home)

func set_speed(rate):
 speed=rate
 cfg.set_value("options","speed",speed)
 cfg.save(SAVE)
 settings()

func characters():
 clear("주인공 선택")
 pic(COVER,Rect2(905,0,767,896),75,104,430,555)
 txt("누구의 운명을 펼칠까요?",565,120,640,60,32,GOLD)
 txt("해적 검사    /    왕국 지하 감옥",565,210,650,54,25)
 txt("동이 트기 전에 자유를 되찾아야 한다.",565,268,650,50)
 txt("드루이드     ·     바드     ·     서리거인\n다른 세 주인공은 이번 체험판에서 선택할 수 없습니다.",565,356,660,100,19,Color("bcaf98"))
 btn("이야기 시작",565,532,275,60,start.bind("intro"),true)

func start(where):
 if cfg.has_section("run"):
  clear("새로운 기록")
  txt("현재 이어하기 기록을 새 게임으로 교체할까요?",100,245,1080,75,26,GOLD,true)
  btn("취소",420,390,200,54,home)
  btn("시작",655,390,200,54,new_game.bind(where),true)
 else: new_game(where)

func new_game(where):
 order=[0,1,2,3]
 spent=[]
 ink=3
 selected=-1
 first=-1
 store_state(where)
 resume_game()

func resume_game():
 order=cfg.get_value("run","order",[0,1,2,3]).duplicate()
 spent=cfg.get_value("run","spent",[]).duplicate()
 ink=cfg.get_value("run","ink",3)
 selected=-1
 first=-1
 match cfg.get_value("run","stage","intro"):
  "watch": watch()
  "edit": board()
  "preview": preview()
  "done": ending()
  "final": play(false)
  "brief": story(true)
  _: story(false)

func story(brief=false):
 store_state("brief" if brief else "intro")
 clear("첫 페이지" if brief else "프롤로그")
 pic(COVER,Rect2(910,5,750,895),805,106,421,540)
 txt("처형 전날" if brief else "빈 서명란",80,150,700,62,36,GOLD)
 var s="책을 펼치자 아직 오지 않은 내일의 날짜가 적혀 있었다.\n\n“해적 검사는 동이 트면 처형된다.”\n\n문장 아래, 서명란만 비어 있다. 깃펜을 집어 들자\n어딘가에서 쇠붙이가 바닥에 부딪히는 소리가 들린다."
 if brief:s="왕국 지하 감옥     ·     생명력 20 / 20     ·     잉크 3\n\n내일 아침이 오기 전에 탈출할 방법을 찾아라.\n\n먼저 오늘의 네 사건을 지켜보세요.\n아직 아무 일도 확정되지 않았습니다."
 txt(s,80,230,710,260,21)
 btn("미래 관측 시작" if brief else "첫 페이지 펼치기",80,545,290,56,watch if brief else story.bind(true),true)

func watch():
 store_state("watch")
 clear("처형 전날   ·   예정된 미래")
 var lines=["“내일은 네 차례다.”\n간수가 사형 선고문을 읽는다.","“손 치워!”\n열쇠를 주우려다 간수에게 맞는다.","“드르렁…”\n열쇠는 이미 간수 옆 탁자 위에 있다.","“조금만 더 일찍 졸았더라면…”\n내일 이송 도중 틈을 노려야 한다."]
 for i in range(4):
  var x=55+i%2*590
  var y=88+floori(i/2.0)*237
  rect(x,y,578,226,"efe1ca")
  scene_art(i,x+3,y+3,326,220)
  txt(TIMES[i]+"  ·  "+EVENTS[i],x+341,y+24,235,42,18,Color("753b24"))
  var l=txt(lines[i],x+341,y+66,222,137,17,Color("29201b"))
  l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 txt("생명력 20 → 17     ·     열쇠 없음     ·     내일 아침 처형장 이송",100,562,1080,50,20,GOLD,true)
 btn("운명 받아들이기",395,629,230,56,confirm_day.bind(true))
 btn("운명 편집하기",645,629,230,56,play.bind(true),true)

func has_key(v):
 return 4 in v or (v[1]==2 and v[2]==1)

func hp(v,u):
 return 17 if 1 in v and not has_key(v) and not 2 in u else 20

func result(v,u):
 return "생명력 %d / 20     ·     "%hp(v,u)+("열쇠 획득    ·    새벽 탈옥 가능" if has_key(v) else "열쇠 없음    ·    처형장 이송")

func desc(t):
 var k=has_key(order)
 return ["내일 아침 처형이 예고된다.","잠든 간수 몰래 열쇠를 챙긴다." if k else ("간수에게 맞아 생명력 3을 잃는다." if hp(order,spent)==17 else "주먹은 피했지만 열쇠를 놓친다."),"간수가 졸며 감시가 느슨해진다.","열쇠를 숨기고 새벽을 기다린다." if k else "이송 도중 탈출할 방법을 찾는다.","간수가 잠든 사이 열쇠를 얻는다.","복도에 물방울 소리만 남는다."][t]

func valid(i):
 match selected:
  0,1:return i in [1,2] and 1 in order and 2 in order
  2:return order[i]==1 and hp(order,spent)==17
  3:return i==3
  4:return order[i] in [1,2]
 return false

func cancel():
 selected=-1
 first=-1
 board()

func board(note=""):
 store_state("edit")
 clear("처형 전날   ·   운명 편집실")
 txt("해적 검사    /    지하 감옥",48,79,410,35,18,GOLD)
 txt("잉크   "+"◆ ".repeat(ink)+"◇ ".repeat(3-ink)+"   %d / 3"%ink,845,79,380,35,19,MINT,true)
 for i in range(4):
  var x=48+298*i
  var t=order[i]
  btn("",x,124,285,252,pick.bind(i),first==i)
  scene_art(4 if t==1 and has_key(order) else t,x+6,131,273,167)
  txt(TIMES[i]+"  ·  "+EVENTS[t],x,302,285,30,18,Color("231912") if first==i else GOLD,true)
  txt(desc(t),x,334,285,31,15,Color("231912") if first==i else PAPER,true)
  if valid(i):rect(x,124,285,5,"68e9d3")
 txt(result(order,spent),48,383,650,37,18,MINT)
 if 3 in spent:txt("예지  ·  "+("새벽 순찰에 틈이 생긴다." if has_key(order) else "이송 행렬이 성문에서 멈춘다."),680,383,550,37,17,GOLD)
 var help="운명 카드를 고른 뒤 사건을 선택하세요." if selected<0 else CARDS_NAME[selected]+"   ·   "+("두 번째 사건을 선택하세요." if first>=0 else "민트색 선이 있는 사건을 선택하세요.")
 txt(note if note!="" else help,48,422,940,35,18)
 var slot=0
 for i in range(5):
  if i in spent:continue
  var x=48+183*slot
  slot+=1
  btn("",x,467,171,229,choose.bind(i),selected==i).disabled=ink<COST[i]
  pic(CARDS,Rect2(i%3*512+2,floori(i/3.0)*512+2,508,508),x+6,473,159,159)
  if ink<COST[i]:rect(x+6,473,159,159,"000000aa")
  var col=Color("261b13") if selected==i else GOLD
  txt(str(COST[i])+"  "+CARDS_NAME[i],x,636,171,28,17,col,true)
  txt(DESC[i],x,665,171,25,14,col,true)
 btn("선택 취소",984,471,246,45,cancel)
 btn("미래 미리보기",984,529,246,52,preview)
 btn("운명 확정",984,596,246,59,confirm_day.bind(false),true)
 txt("버린 카드  %d장"%spent.size(),984,663,246,30,16,GOLD,true)

func choose(i):
 first=-1
 selected=i if selected!=i else -1
 if selected>=0 and not [0,1,2,3].any(valid):
  selected=-1
  board("현재 이 카드를 적용할 사건이 없습니다.")
 else:board()

func pick(i):
 if not valid(i):
  board(desc(order[i]) if selected<0 else "이 사건에는 사용할 수 없습니다.")
  return
 if selected<2 and (first<0 or first==i):
  first=i if first<0 else -1
  board()
  return
 var v=order.duplicate()
 if selected==0:
  v[1]=order[2]
  v[2]=order[1]
 if selected==1:v=[0,4,5,3]
 if selected==4:v[i]=5
 clear("변경 확인   ·   "+CARDS_NAME[selected])
 var health=hp(v,spent+[selected])
 var got_key=has_key(v)
 var tale=""
 match selected:
  0:
   tale="간수가 조는 틈을 타서 바닥에 떨어진 열쇠를 주웠다.\n검사는 간수가 깨기 전에 열쇠를 소매 안에 숨겼다."
  1:
   tale="간수가 꾸벅 고개를 떨구는 순간, 허리춤에서 열쇠가 떨어졌다.\n검사는 열쇠를 주워 소매 안에 감췄다."
  2:
   tale="열쇠를 향해 손을 뻗자 간수가 주먹을 휘둘렀다.\n검사는 가까스로 몸을 피했지만, 간수가 먼저 열쇠를 챙겼다."
  3:
   if got_key:
    tale="검사는 손안의 열쇠를 쥐고 눈을 감았다.\n새벽 순찰이 끝난 뒤 복도가 잠시 비는 모습이 보였다."
   else:
    tale="검사의 눈앞에 내일 아침의 이송 행렬이 떠올랐다.\n성문 앞에서 수레가 멈추자 경비병들이 잠시 등을 돌렸다."
  4:
   if v[1]==5:
    tale="간수는 열쇠를 허리춤에 단단히 매단 채 잠들었다.\n검사가 아무리 팔을 뻗어도 열쇠에는 손이 닿지 않았다."
   else:
    tale="간수는 저녁까지 눈을 붙이지 않았다.\n검사는 열쇠를 주우려다 간수에게 맞고 빈손으로 물러났다."
 txt(tale,70,102,1140,124,26,GOLD,true)
 var action="새벽에 감방 문 열기" if got_key else "이송 중 탈출 기회 찾기"
 if selected==3:
  action="순찰이 끝나면 탈출 시도" if got_key else "성문 앞에서 탈출 시도"
 var values=["%d / 20   (%s)"%[health,"피해 없음" if health==20 else "−3"],"감옥 열쇠 1개" if got_key else "없음",action]
 for j in range(3):
  var x=100+j*360
  rect(x,256,352,128,"162321")
  rect(x,256,352,2,"967749")
  txt(["생명력","물품 획득","행동"][j],x,271,352,34,18,GOLD,true)
  txt(values[j],x,313,352,48,21,Color("ef9987") if j==0 and health<20 else PAPER,true)
 txt("잉크   %d → %d"%[ink,ink-COST[selected]],80,409,1120,50,22,MINT,true)
 btn("취소",390,501,235,54,cancel)
 btn("변경 확정",655,501,235,54,apply_card.bind(v),true)

func apply_card(v):
 order=v
 ink-=COST[selected]
 spent.append(selected)
 cancel()

func preview():
 store_state("preview")
 clear("편집한 하루의 기록")
 for i in range(4):
  var t=order[i]
  var y=116+96*i
  txt(TIMES[i],125,y,95,55,19,GOLD)
  txt((EVENTS[i]+" → " if t!=i else "")+EVENTS[t],230,y,390,55,21,MINT if t!=i else PAPER)
  txt(desc(t),638,y,575,55,19)
  rect(125,y+74,1020,1,"705b43")
 txt(result(order,spent),90,506,1100,55,23,GOLD,true)
 btn("추가 편집",390,601,230,56,cancel)
 btn("운명 확정",660,601,230,56,confirm_day.bind(false),true)

func confirm_day(original):
 clear("운명을 확정할까요?")
 txt(result(order,spent),70,240,1140,65,27,GOLD,true)
 txt("확정하면 오늘의 편집이 끝납니다.",80,320,1120,50,20,PAPER,true)
 btn("돌아가기",390,430,230,54,watch if original else cancel)
 btn("운명 실현",660,430,230,54,play.bind(false),true)

func play(rewind):
 store_state("watch" if rewind else "final")
 for i in ([3,2,1,0] if rewind else [0,1,2,3]):
  clear("시간을 되감는 중" if rewind else "운명 실현")
  var t=order[i]
  scene_art(4 if t==1 and has_key(order) else t,340,100,600,400)
  txt(TIMES[i]+"   ·   "+EVENTS[t],110,512,1060,45,25,GOLD,true)
  txt(desc(t),110,566,1060,40,20,PAPER,true)
  btn("건너뛰기",540,632,200,50,cancel if rewind else ending)
  var token=turn
  await get_tree().create_timer((0.42 if rewind else 2.0)/speed).timeout
  if token!=turn:return
 if rewind:cancel()
 else:ending()

func ending():
 store_state("done")
 clear("첫날의 기록")
 txt("감옥 열쇠 확보" if has_key(order) else "이송 중 탈출 준비",90,170,1100,70,38,GOLD,true)
 txt(result(order,spent),90,270,1100,60,24,PAPER,true)
 txt("DAY 02    /    "+("새벽의 탈옥" if has_key(order) else "처형장으로 가는 길")+"     ·     첫날 체험 종료",90,356,1100,55,21,MINT,true)
 btn("메인으로 돌아가기",480,495,320,60,home,true)

func fit_preview():
 scale = Vector2.ONE * minf(size.x / 1280.0, size.y / 720.0)
