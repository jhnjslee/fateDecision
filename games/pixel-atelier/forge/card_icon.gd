extends Control

const SHAPES := {
	"parry": [".....O.........", "....OHOO.......", "...OHHBBO......", "..OHHBSBBO.....", ".OHHBSSBBBO....", ".OHBBCSBBBO..H.", ".OHBBBCBBBO..H.", "..OHBBBBBO.HHHH", "..OHBBBBBO...H.", "...OHBBBO....H.", "....OHBO.......", ".....OO........"],
	"hammer": ["....OOOOOOO....", "...OHSSSSBBO...", "...OHSSSSBBO...", "...OHBBBBBBO...", "....OOOOOOO....", "......ORO......", ".....ORO.......", "....ORO........", "...ORO.........", "..ORO..........", "..OO...........", "..............."],
	"jab": ["...........HHO.", "..........HSOO.", ".........HSBO..", "........HSBO...", ".......HSBO....", "......HSBO.....", "...H.HSBO......", "...OHBBO.......", "....OROO.......", "...ORO.H.......", "..ORO..........", "..OO..........."],
	"guard": ["....OOOOOOO....", "...OHSSSSSBO...", "..OHSBBBBBBO...", "..OHSBSBSBBO...", "..OHSBBBBBBO...", "..OHSBSBSBBO...", "..OHSBBBBBBO...", "..OHSBSBSBBO...", "..OHSBBBBBBO...", "...OBBBBBBO....", "....OOOOOO.....", "..............."],
	"stoke": ["...........H...", "..........HC...", ".........HHC...", "...OOO...HRC...", "..ORHRO...CO...", ".ORHHHRO.OO....", ".ORHHHHHRBO....", ".ORHHHRRBO.....", "..ORRRRO.......", "...OOOO........", "...............", "..............."],
	"mirror": [".....H.........", "....HCH........", "...HCSCH.......", "..HCSBSCH......", ".HCSBSBSCH..H..", "..HCSBSCH...H..", "...HCSCH..HHHHH", "....HCH.....H..", ".....H......H..", ".....B.........", "....ORO........", "...ORRRO......."],
	"brand": [".....C..H.C....", "....CHRHHRC....", "...OHHCHHHBO...", "...OHHHCHHBO...", "....OOOOOOO....", "....C.ORO.C....", ".....ORO.......", "...CORO........", "...ORO.C.......", "..ORO..........", "..OO...........", "..............."],
	"bellows": [".........H..H..", "..........HC...", ".........HH....", "...OOO...HRC...", "..OBHBO...CO...", ".OBHHHBO.OO....", ".OBHHHHHCSO....", ".OBHHHBCSO.....", "..OBBBBO.......", "...OOOO........", "...............", "..............."],
}

var glyph := "hammer"
var accent := Color("ed9b64")
var pixel := 6


func _draw() -> void:
	var rows: Array = SHAPES[glyph]
	var ink := accent.darkened(0.72)
	var palette := {"O": ink, "B": accent.darkened(0.28), "S": accent.lightened(0.2), "H": accent.lightened(0.67), "C": Color("fff0cb"), "R": Color("ab6956")}
	var origin := (size - Vector2(rows[0].length() * pixel, rows.size() * pixel)) / 2.0
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var code := row[x]
			if code != ".":
				draw_rect(Rect2(origin.floor() + Vector2(x * pixel, y * pixel), Vector2(pixel, pixel)), palette[code])
