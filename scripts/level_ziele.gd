class_name LevelZiele
## Die Level-Ziele: Für das nächste Zoo-Level braucht man genug Erfahrung UND muss diese Ziele schaffen.
## Jede Zeile gehört zu dem Level, in dem man gerade ist. [Art des Ziels, Zielwert]

const ZIELE := {
	1: [["tiere", 3], ["stand", 1]],
	2: [["arten", 2], ["gaeste", 15]],
	3: [["glueck", 2], ["personal", 1]],
	4: [["sterne", 3], ["gewinn", 1000]],
	5: [["arten", 4], ["karte", 2]],
	6: [["babys", 1], ["zufrieden", 75], ["pruefer", 2]],
	7: [["pruefer", 3], ["gaeste", 50]],
	8: [["arten", 6], ["gewinn", 2500]],
	9: [["glueck", 5], ["personal", 4]],
	10: [["karte", 3], ["sterne", 4], ["pruefer", 3]],
	11: [["selten", 2], ["arten", 9]],
	12: [["pruefer", 4], ["gaeste", 100]],
	13: [["babys", 3], ["gewinn", 5000]],
	14: [["arten", 12], ["karte", 4]],
	15: [["glueck", 8], ["zufrieden", 85]],
	16: [["pruefer", 4], ["tiere", 40]],
	17: [["arten", 16], ["gewinn", 8000]],
	18: [["sterne", 5], ["gaeste", 150]],
	19: [["pruefer", 5], ["arten", 20]],
}

const TEXTE := {
	"tiere": "Habe %d Tiere in deinen Gehegen",
	"arten": "Habe %d verschiedene Tierarten in Gehegen",
	"stand": "Baue %d Imbiss",
	"gaeste": "Habe %d Gäste gleichzeitig im Zoo",
	"glueck": "Habe %d Gehege mit glücklichen Tieren (ab 70 %%)",
	"personal": "Stelle %d Mitarbeiter ein",
	"sterne": "Erreiche %d Zoo-Sterne",
	"gewinn": "Verdiene an einem Tag %d $ mehr, als du ausgibst",
	"karte": "Schalte %d Karten frei",
	"babys": "Bekomme %d Babys im Brut-Anbau",
	"zufrieden": "Erreiche %d %% Gäste-Zufriedenheit",
	"pruefer": "Bekomme vom Zoo-Prüfer %d Sterne",
	"selten": "Fange %d seltene Tiere (oder noch seltenere)",
}

## Ziele, die mitgezählt werden, solange man in diesem Level ist (alle anderen gelten sofort).
const ZAEHLER := ["babys", "selten"]


## Die Ziele für das Level als Liste von {"typ", "ziel", "text"}.
static func fuer_level(level: int) -> Array:
	var liste: Array = []
	for z in ZIELE.get(level, []):
		var text: String = TEXTE[z[0]] % z[1]
		if z[0] == "stand" and z[1] > 1:
			text = "Baue %d Imbisse" % z[1]
		if z[0] == "babys" and z[1] == 1:
			text = "Bekomme 1 Baby im Brut-Anbau"
		liste.append({"typ": z[0], "ziel": int(z[1]), "text": text})
	return liste


## Wie viele Mitarbeiter einer Sorte man pro Karte haben darf.
static func personal_max(level: int) -> int:
	return clampi(1 + level / 3, 1, 6)
