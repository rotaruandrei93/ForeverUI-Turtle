"""writes src/PanelTexts.lua: names of the settings window from DragonUI's translations (MIT), and our own"""
import re, sys
KEYS = """Core|Frames|Bars|Interface|General|Modules|Enhancements|Profiles|Unit Frames|Nameplates|Auras|Action Bars|Additional Bars
Cast Bars|Minimap|Quest Tracker|Chat|Micro Menu|Bags|Panels|About|UI Scale|Quick Actions|Layout Presets|Settings Window|Editor Mode
KeyBind Mode|Search settings...|Player|Target|Focus|Pet|Target of Target|Party|Layout|Visibility|Character|World Map|Loot Window
Buttons Shown|Columns|Scale|Stance Bar|Pet Bar|Range Indicator|Swing Timer|Personal Resource Display|Low HP Alert|Auto-Accept
Grayscale Icons|Show Header Background|Font Size|Style|Buttons|Visible Alpha|Hidden Alpha|Fade In Duration|Fade Out Duration""".replace("\n", "|").split("|")
OWN = {
 "Game": ("Jeu", "Spiel", "Juego", "Игра"),
 "Tooltips": ("Infobulles", "Tooltips", "Descripciones", "Подсказки"),
 "Level-Up": ("Passage de niveau", "Stufenaufstieg", "Subida de nivel", "Новый уровень"),
 "Merchants": ("Marchands", "Händler", "Mercaderes", "Торговцы"),
 "Macros": ("Macros", "Makros", "Macros", "Макросы"),
 "Loot": ("Butin", "Beute", "Botín", "Добыча"),
 "Item Quality": ("Qualité des objets", "Gegenstandsqualität", "Calidad de objetos", "Качество предметов"),
 "In Combat": ("En combat", "Im Kampf", "En combate", "В бою"),
 "Everyday": ("Au quotidien", "Alltag", "Uso diario", "Повседневное"),
 "Moving": ("Déplacement", "Verschieben", "Mover", "Перемещение"),
 "Health and Power": ("Vie et ressources", "Leben und Ressourcen", "Salud y recursos", "Здоровье и ресурсы"),
 "Raid Frames": ("Cadres de raid", "Schlachtzugsrahmen", "Marcos de banda", "Рамки рейда"),
 "Names": ("Noms", "Namen", "Nombres", "Имена"),
 "Eagles and Vultures": ("Aigles et vautours", "Adler und Geier", "Águilas y buitres", "Орлы и грифы"),
 "Experience Bar": ("Barre d'expérience", "Erfahrungsleiste", "Barra de experiencia", "Полоса опыта"),
 "More": ("Autres", "Weiteres", "Más", "Ещё"),
 "Reset": ("Réinitialiser", "Zurücksetzen", "Restablecer", "Сброс"),
 "Reset Positions": ("Réinitialiser les positions", "Positionen zurücksetzen", "Restablecer posiciones", "Сбросить положения"),
 "Reset All Settings": ("Réinitialiser tous les réglages", "Alle Einstellungen zurücksetzen", "Restablecer todos los ajustes", "Сбросить все настройки"),
 "Set all options of ForeverUI back to their defaults? Saved layouts are kept. The interface reloads.": (
   "Remettre toutes les options de ForeverUI par défaut ? Les dispositions enregistrées sont gardées. L'interface se recharge.",
   "Alle Optionen von ForeverUI auf Standard setzen? Gespeicherte Layouts bleiben. Die Oberfläche wird neu geladen.",
   "¿Restablecer todas las opciones de ForeverUI? Se conservan las distribuciones guardadas. La interfaz se recarga.",
   "Вернуть все настройки ForeverUI к исходным? Сохранённые раскладки останутся. Интерфейс перезагрузится."),
 "These modules change how the whole interface works; most start after a reload.": (
   "Ces modules changent le fonctionnement de toute l'interface ; la plupart démarrent après un rechargement.",
   "Diese Module ändern die ganze Oberfläche; die meisten starten nach einem Neuladen.",
   "Estos módulos cambian toda la interfaz; la mayoría empieza tras recargar.",
   "Эти модули меняют весь интерфейс; большинство включается после перезагрузки."),
 "Version %s. The look of this window follows DragonUI (NeticSoul, MIT). Type /fui to open it, /fui move to move things, /kb to bind keys.": (
   "Version %s. L'apparence de cette fenêtre suit DragonUI (NeticSoul, MIT). /fui l'ouvre, /fui move déplace les éléments, /kb attribue les touches.",
   "Version %s. Das Aussehen dieses Fensters folgt DragonUI (NeticSoul, MIT). /fui öffnet es, /fui move verschiebt Elemente, /kb belegt Tasten.",
   "Versión %s. El aspecto de esta ventana sigue a DragonUI (NeticSoul, MIT). /fui la abre, /fui move mueve elementos, /kb asigna teclas.",
   "Версия %s. Вид окна — по DragonUI (NeticSoul, MIT). /fui открывает его, /fui move перемещает элементы, /kb назначает клавиши."),
 "Latency on the Cast Bar": ("Latence sur la barre d'incantation", "Latenz auf der Zauberleiste", "Latencia en la barra de lanzamiento", "Задержка на полосе заклинаний"),
 "A red end as long as your delay: a new spell can be started there.": (
   "Un bout rouge de la longueur de votre latence : un nouveau sort peut y être lancé.", "Ein rotes Ende so lang wie Ihre Verzögerung: Dort kann schon der nächste Zauber beginnen.",
   "Un extremo rojo tan largo como tu retraso: ahí ya puedes lanzar otro hechizo.", "Красный край длиной в вашу задержку: там уже можно начинать новое заклинание."),
 "Latency Line": ("Ligne de latence", "Latenzlinie", "Línea de latencia", "Линия задержки"),
 "The line under the last button: green, yellow or red.": ("La ligne sous le dernier bouton : verte, jaune ou rouge.", "Die Linie unter dem letzten Knopf: grün, gelb oder rot.",
   "La línea bajo el último botón: verde, amarilla o roja.", "Линия под последней кнопкой: зелёная, жёлтая или красная."),
 "Try the Banner": ("Essayer la bannière", "Banner testen", "Probar el cartel", "Показать баннер"),
 "Fading": ("Fondu", "Ausblenden", "Atenuación", "Затухание"),
 "Move Everything Freely": ("Tout déplacer", "Alles frei verschieben", "Mover todo libremente", "Свободное перемещение"),
 "Class Colors": ("Couleurs de classe", "Klassenfarben", "Colores de clase", "Цвета классов"),
 "Defaults": ("Par défaut", "Standard", "Por defecto", "По умолчанию"),
}
import os, glob
here = os.path.dirname(os.path.abspath(__file__))
# English|fr|de|es|ru
for line in open(here + "/panel_own.txt", encoding="utf-8"):
    if line.strip():
        k, *v = line.rstrip("\n").split("|")
        assert len(v) == 4, line
        OWN[k] = tuple(v)
# whatever the files ask for
for f in sorted(glob.glob(here + "/../src/*.lua")):
    if "Texts" not in f:
        for k in re.findall(r'\bD\["((?:[^"\\]|\\.)*)"\]', open(f, encoding="utf-8").read()):
            if k not in KEYS and k not in OWN: KEYS.append(k)
LANGS = ("frFR", "deDE", "esES", "ruRU")
src = sys.argv[1]
drag = {}
for l in LANGS:
    text = open("%s/%s.lua" % (src, l), encoding="utf-8").read()
    drag[l] = dict(re.findall(r'L\["(.*?)"\]\s*=\s*"(.*?)"', text))
FIX = {"frFR": {"Visibility": "Visibilité", "Hidden Alpha": "Alpha caché", "Fade In Duration": "Durée d'apparition", "Fade Out Duration": "Durée de disparition"},
       "deDE": {"Bars": "Leisten", "Core": "Grundlagen", "Cast Bars": "Zauberleisten", "Buttons": "Tasten", "Buttons Shown": "Gezeigte Tasten"},
       "esES": {"General": "General"}, "ruRU": {"Unit Frames": "Рамки"}}
out = ['-- Names in the settings window: by tools/panel_texts.py, not to be edited here. Those of DragonUI are',
       "-- from its translations (MIT, (c) 2026 NeticSoul). The English text is the key.", "",
       "local ForeverUI = ForeverUI or {}", "_G.ForeverUI = ForeverUI", "", "local TEXTS = {}"]
q = lambda s: '"' + s.replace('"', '\\"') + '"'
for i, l in enumerate(LANGS):
    out.append("TEXTS.%s = {" % l)
    for k in KEYS:
        v = FIX[l].get(k) or drag[l].get(k)
        if v and v != k: out.append("\t[%s] = %s," % (q(k), q(v)))
        elif not v: print("missing", l, k)
    for k, v in OWN.items(): out.append("\t[%s] = %s," % (q(k), q(v[i])))
    out.append("}")
out += ["", "local own = TEXTS[GetLocale()] or {}", "ForeverUI.PanelTexts = setmetatable({}, { __index = function(_, key) return own[key] or key end })", ""]
open("src/PanelTexts.lua", "w", encoding="utf-8").write("\n".join(out))
