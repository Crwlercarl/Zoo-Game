class_name Safari
## Die Safari in der Savanne: keine Gehege und keine Fußwege. Tiere laufen frei herum,
## wohnen in Unterschlüpfen, fressen Gras oder jagen. Gäste fahren im Jeep über die Spur.

const KARTE := 1 # die Savanne
const PLATZ_JE_UNTERSCHLUPF := 6 # so viele Tiere einer Art wohnen in einem Unterschlupf
const ZUSCHLAG := 5 # die Safari-Fahrt kostet pro Fahrgast so viel extra
const JEEP_TEMPO := 2.3 # so viel schneller als ein Gast zu Fuß
const REVIER := 7.0 # so weit (in Kacheln) laufen Tiere von ihrem Unterschlupf weg
const JUNG_DAUER := 120.0 # so lange ist ein Jungtier klein

# Wie viel Gras ein Pflanzenfresser frisst (ein Zebra = 1)
const GRAS_BEDARF := {"flamingo": 0.35, "strauss": 0.5, "zebra": 1.0, "bueffel": 1.3, "giraffe": 1.3, "nashorn": 1.6, "nilpferd": 1.8, "elefant": 2.2}
# Wen ein Fleischfresser jagt
const BEUTE := {"loewe": ["zebra", "flamingo", "strauss", "bueffel", "giraffe"]}
# Sekunden zwischen zwei Babys eines Paares (wenn es satt ist)
const BABY_ZEIT := {"strauss": 150.0, "flamingo": 170.0, "bueffel": 220.0, "nilpferd": 330.0, "zebra": 190.0, "giraffe": 260.0,
	"nashorn": 320.0, "elefant": 360.0, "loewe": 300.0}

# Gras: wächst nach, aber nur auf Wiese (nicht auf Sand, Stein oder der Spur)
const GRAS_WACHSEN := 0.011
const GRAS_FRESSEN := 0.00055 # pro Grasbedarf und Sekunde
const JAGD_HUNGER := 0.55 # ab so viel Hunger geht ein Löwe auf die Jagd
const LOEWE_HUNGER := 1.0 / 240.0 # pro Sekunde
const PFLANZEN_HUNGER := 1.0 / 150.0 # pro Sekunde, wenn kein Gras mehr da ist
const ABWANDER_PAUSE := 30.0 # verhungernde Tiere wandern nicht alle auf einmal ab


static func fleischfresser(art: String) -> bool:
	return BEUTE.has(TierDaten.basis(art))


static func rolle_name(art: String) -> String:
	return "Fleischfresser" if fleischfresser(art) else "Pflanzenfresser"


static func ist_beute(art: String) -> bool:
	var b := TierDaten.basis(art)
	for jaeger in BEUTE:
		if b in BEUTE[jaeger]:
			return true
	return false


static func gras_bedarf(art: String) -> float:
	return float(GRAS_BEDARF.get(TierDaten.basis(art), 0.0))


static func baby_zeit(art: String) -> float:
	return float(BABY_ZEIT.get(TierDaten.basis(art), 180.0))
