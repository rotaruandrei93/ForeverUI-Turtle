ForeverUI_File(function() setfenv(1, ForeverUI_Env)
-- Names of the movable elements, and what the mover says (Mover.lua)

local ForeverUI = ForeverUI or {}
_G.ForeverUI = ForeverUI

local TEXTS = {}
TEXTS.enUS = {
	mainBar = "Main Bar", bottomLeft = "Bottom Left Bar", bottomRight = "Bottom Right Bar", right = "Right Bar", right2 = "Right Bar 2",
	pet = "Pet Bar", stance = "Stance Bar", experience = "Experience Bar", reputation = "Reputation Bar", bar6 = "Action Bar 6", bar7 = "Action Bar 7",
	player = "Player", target = "Target", focus = "Focus", party = "Party %d", minimap = "Minimap", clock = "Clock", timer = "Timer",
	bagBar = "Bags", menuBar = "Menu", buffs = "Buffs", debuffs = "Debuffs", weapon = "Weapon Enchants", castbar = "Cast Bar",
	targetoftarget = "Target of Target", rolls = "Loot Rolls", eagleLeft = "Left Statue", eagleRight = "Right Statue",
	durability = "Durability",
	levelup = "Level-Up Banner", reached = "You've Reached", level = "Level %d", talentPoint = "%d Talent Point", talentPoints = "%d Talent Points",
	title = "Moving the Interface", help = "Drag: move     Right-click: put back     Mouse wheel: size",
}
TEXTS.frFR = {
	mainBar = "Barre principale", bottomLeft = "Barre en bas à gauche", bottomRight = "Barre en bas à droite", right = "Barre de droite", right2 = "Barre de droite 2",
	pet = "Barre du familier", stance = "Barre de posture", experience = "Barre d'expérience", reputation = "Barre de réputation", bar6 = "Barre d'action 6", bar7 = "Barre d'action 7",
	player = "Joueur", target = "Cible", focus = "Focalisation", party = "Groupe %d", minimap = "Minicarte", clock = "Horloge", timer = "Chronomètre",
	bagBar = "Sacs", menuBar = "Menu", buffs = "Améliorations", debuffs = "Affaiblissements", weapon = "Enchantements d'arme", castbar = "Barre d'incantation",
	targetoftarget = "Cible de la cible", rolls = "Jets de butin", eagleLeft = "Statue de gauche", eagleRight = "Statue de droite",
	durability = "Durabilité",
	levelup = "Bannière de niveau", reached = "Vous avez atteint", level = "Niveau %d", talentPoint = "%d point de talent", talentPoints = "%d points de talent",
	title = "Déplacement de l'interface", help = "Glisser : déplacer     Clic droit : remettre en place     Molette : taille",
}
TEXTS.deDE = {
	mainBar = "Hauptleiste", bottomLeft = "Leiste unten links", bottomRight = "Leiste unten rechts", right = "Rechte Leiste", right2 = "Rechte Leiste 2",
	pet = "Begleiterleiste", stance = "Haltungsleiste", experience = "Erfahrungsleiste", reputation = "Rufleiste", bar6 = "Aktionsleiste 6", bar7 = "Aktionsleiste 7",
	player = "Spieler", target = "Ziel", focus = "Fokus", party = "Gruppe %d", minimap = "Minikarte", clock = "Uhr", timer = "Stoppuhr",
	bagBar = "Taschen", menuBar = "Menü", buffs = "Stärkungen", debuffs = "Schwächungen", weapon = "Waffenverzauberungen", castbar = "Zauberleiste",
	targetoftarget = "Ziel des Ziels", rolls = "Würfelfenster", eagleLeft = "Linke Statue", eagleRight = "Rechte Statue",
	durability = "Haltbarkeit",
	levelup = "Stufenaufstieg", reached = "Ihr habt erreicht:", level = "Stufe %d", talentPoint = "%d Talentpunkt", talentPoints = "%d Talentpunkte",
	title = "Oberfläche verschieben", help = "Ziehen: verschieben     Rechtsklick: zurücksetzen     Mausrad: Größe",
}
TEXTS.esES = {
	mainBar = "Barra principal", bottomLeft = "Barra inferior izquierda", bottomRight = "Barra inferior derecha", right = "Barra derecha", right2 = "Barra derecha 2",
	pet = "Barra de mascota", stance = "Barra de actitud", experience = "Barra de experiencia", reputation = "Barra de reputación", bar6 = "Barra de acción 6", bar7 = "Barra de acción 7",
	player = "Jugador", target = "Objetivo", focus = "Foco", party = "Grupo %d", minimap = "Minimapa", clock = "Reloj", timer = "Cronómetro",
	bagBar = "Bolsas", menuBar = "Menú", buffs = "Beneficios", debuffs = "Perjuicios", weapon = "Encantamientos de arma", castbar = "Barra de lanzamiento",
	targetoftarget = "Objetivo del objetivo", rolls = "Tiradas de botín", eagleLeft = "Estatua izquierda", eagleRight = "Estatua derecha",
	durability = "Durabilidad",
	levelup = "Aviso de subida de nivel", reached = "Has alcanzado", level = "Nivel %d", talentPoint = "%d punto de talento", talentPoints = "%d puntos de talento",
	title = "Mover la interfaz", help = "Arrastrar: mover     Clic derecho: restaurar     Rueda: tamaño",
}
TEXTS.ruRU = {
	mainBar = "Основная панель", bottomLeft = "Нижняя левая панель", bottomRight = "Нижняя правая панель", right = "Правая панель", right2 = "Правая панель 2",
	pet = "Панель питомца", stance = "Панель стоек", experience = "Полоса опыта", reputation = "Полоса репутации", bar6 = "Панель команд 6", bar7 = "Панель команд 7",
	player = "Игрок", target = "Цель", focus = "Фокус", party = "Группа %d", minimap = "Миникарта", clock = "Часы", timer = "Секундомер",
	bagBar = "Сумки", menuBar = "Меню", buffs = "Положительные эффекты", debuffs = "Отрицательные эффекты", weapon = "Чары на оружии", castbar = "Полоса заклинаний",
	targetoftarget = "Цель цели", rolls = "Розыгрыш добычи", eagleLeft = "Левая статуя", eagleRight = "Правая статуя",
	durability = "Прочность",
	levelup = "Новый уровень", reached = "Вы достигли", level = "Уровень %d", talentPoint = "%d очко талантов", talentPoints = "%d очков талантов",
	title = "Перемещение интерфейса", help = "Тянуть: переместить     Правый щелчок: вернуть     Колесо: размер",
}
ForeverUI.MoverTexts = setmetatable(TEXTS[GetLocale()] or TEXTS.enUS, { __index = TEXTS.enUS })
end)
