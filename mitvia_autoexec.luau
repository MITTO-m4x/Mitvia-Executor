
-- Mitvia host shim: the UI expects a host-provided executor table (a legacy `charizard` table is still accepted).
-- Define it here so every `mitvia.*` reference below resolves to these implementations
-- unless the running executor already supplied a richer one.
local mitvia = (type(mitvia) == "table" and mitvia) or (type(charizard) == "table" and charizard) or {}
mitvia.asset = mitvia.asset or function() return nil end
mitvia.schedule_script = mitvia.schedule_script or function(source)
	local fn, compileError = loadstring(source)
	if not fn then error(compileError, 0) end
	task.spawn(fn)
end
mitvia.run_autoexec = mitvia.run_autoexec or function() end
mitvia.run_queueonteleport_cache = mitvia.run_queueonteleport_cache or function() end

local Players = game:GetService("Players")
local player = Players and Players.LocalPlayer
while not player do
	task.wait(0.25)
	Players = game:GetService("Players")
	player = Players and Players.LocalPlayer
end

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local LogService = game:GetService("LogService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local hostScript = typeof(script) == "Instance" and script or nil

local playerGui = player:WaitForChild("PlayerGui")
local uiParent = playerGui
for _, holder in ipairs({ playerGui, uiParent }) do
	local previous = holder:FindFirstChild("AndroidExecutorUI")
	if previous then previous:Destroy() end
end
pcall(function()
	local env = type(getgenv) == "function" and getgenv() or _G
	if type(env.__mitvia) == "table" then
		for _, object in ipairs(env.__mitvia) do pcall(function() object:Destroy() end) end
	end
	env.__mitvia = {}
end)
local function randomName()
	local characters = {}
	for index = 1, math.random(12, 22) do
		local pick = math.random(1, 62)
		characters[index] = string.char(pick <= 26 and 96 + pick or pick <= 52 and 38 + pick or pick - 5)
	end
	return table.concat(characters)
end

pcall(function()
	if type(makefolder) ~= "function" then return end
	for _, folder in ipairs({ "Mitvia" }) do
		if type(isfolder) ~= "function" or not isfolder(folder) then pcall(makefolder, folder) end
	end
	if type(isfile) ~= "function" or type(readfile) ~= "function" or type(writefile) ~= "function" then return end
	for old, new in pairs({
		["charizard_settings.json"] = "Mitvia/settings.json",
		["charizard_scripts.json"] = "Mitvia/scripts.json",
		["charizard_key.txt"] = "Mitvia/key.txt",
		["Charizard/settings.json"] = "Mitvia/settings.json",
		["Charizard/scripts.json"] = "Mitvia/scripts.json",
		["Charizard/key.txt"] = "Mitvia/key.txt",
	}) do
		pcall(function()
			if isfile(old) and not isfile(new) then writefile(new, readfile(old)) end
		end)
	end
end)

local SAMPLE = [[-- Mitvia
print("Mitvia")]]

local KEY_SYSTEM = {
	enabled = false,
	link = "https://Mitvia",
	file = "Mitvia/key.txt",
	info = nil,
	check = function(key)
		return key == "TEST"
	end,
}

local C
do
	local THEMES = {
		order = { "Nebula", "Ocean", "Crimson", "Emerald", "Sunset", "Mono" },
		Nebula = { hue = 0.76, sat = 1 },
		Ocean = { hue = 0.55, sat = 1 },
		Crimson = { hue = 0.99, sat = 1 },
		Emerald = { hue = 0.39, sat = 1 },
		Sunset = { hue = 0.06, sat = 1 },
		Mono = { hue = 0, sat = 0 },
	}
	local chosen = "Nebula"
	pcall(function()
		local file = "Mitvia/settings.json"
		if type(isfile) ~= "function" or type(readfile) ~= "function" or not isfile(file) then return end
		local stored = game:GetService("HttpService"):JSONDecode(readfile(file))
		if type(stored) == "table" and type(stored.theme) == "string" and THEMES[stored.theme] then chosen = stored.theme end
	end)
	local theme = THEMES[chosen]
	local function tone(s, v) return Color3.fromHSV(theme.hue, math.clamp(s * theme.sat, 0, 1), v) end
	C = {
		black = tone(0.55, 0.065), button = tone(0.42, 0.105), hover = tone(0.40, 0.17),
		tabActive = tone(0.50, 0.28), tabIdle = tone(0.35, 0.09),
		text = tone(0.07, 0.92), muted = tone(0.20, 0.64),
		active = tone(0.38, 1), accent = tone(0.78, 1),
		lineNumber = tone(0.22, 0.42), selection = tone(0.60, 0.58),
		success = Color3.fromRGB(110, 224, 160),
		stroke = tone(0.55, 0.62), logo = tone(0.18, 1), plate = tone(0.50, 0.06),
		gradA = tone(0.55, 0.15), gradB = tone(0.65, 0.05), gradC = tone(0.55, 0.17),
		theme = chosen, themes = THEMES,
	}
end

local T, localize, i18n
do
i18n = {
	language = "en",
	order = { "en", "vi", "pt", "es", "fr", "ru", "pl", "de" },
	names = { en = "English", vi = "Tiếng Việt", pt = "Português", es = "Español", ru = "Русский", pl = "Polski", de = "Deutsch", fr = "Français" },
	bound = {},
	strings = {
		fr = {
			["Script %d"] = "Script %d",
			["[Unprintable value]"] = "[Valeur non affichable]",
			["[%d bytes omitted from this label]"] = "[%d octets omis de ce libellé]",
			["[hidden]"] = "[masqué]",
			["No scripts open"] = "Aucun script ouvert",
			["Create a tab to start editing."] = "Créez un onglet pour commencer à éditer.",
			["New script"] = "Nouveau script",
			["Import rejected: native editor accepts at most %d UTF-8 bytes; current script preserved."] = "Import refusé : l'éditeur accepte au maximum %d octets UTF-8 ; le script actuel est conservé.",
			["Import rejected: source is not valid UTF-8; current script preserved."] = "Import refusé : le code n'est pas de l'UTF-8 valide ; le script actuel est conservé.",
			["Renamed to %s"] = "Renommé en %s",
			["New script · tap its tab to rename"] = "Nouveau script · touchez son onglet pour le renommer",
			["Save"] = "Enregistrer",
			["Paste"] = "Coller",
			["Clear"] = "Effacer",
			["Run"] = "Exécuter",
			["Edit"] = "Modifier",
			["Reading clipboard…"] = "Lecture du presse-papiers…",
			["Clipboard read timed out; current script preserved."] = "Délai de lecture du presse-papiers dépassé ; le script actuel est conservé.",
			["Clipboard read failed; current script preserved."] = "Échec de la lecture du presse-papiers ; le script actuel est conservé.",
			["Use your Android keyboard's Paste action in this editor."] = "Utilisez l'action Coller de votre clavier Android dans cet éditeur.",
			["Clipboard rejected: host must return text; current script preserved."] = "Presse-papiers refusé : l'hôte doit renvoyer du texte ; le script actuel est conservé.",
			["Clipboard rejected: text is not valid UTF-8; current script preserved."] = "Presse-papiers refusé : le texte n'est pas de l'UTF-8 valide ; le script actuel est conservé.",
			["Paste rejected: result exceeds %d UTF-8 bytes. Current script preserved."] = "Collage refusé : le résultat dépasse %d octets UTF-8. Le script actuel est conservé.",
			["Paste rejected: selection splits a UTF-8 character. Current script preserved."] = "Collage refusé : la sélection coupe un caractère UTF-8. Le script actuel est conservé.",
			["Inserted %d clipboard bytes"] = "%d octets insérés depuis le presse-papiers",
			["Editor cleared"] = "Éditeur effacé",
			["Welcome back"] = "Bon retour",
			["Welcome back, %s"] = "Bon retour, %s",
			["Console"] = "Console",
			["Settings"] = "Paramètres",
			["Quick scripts"] = "Scripts rapides",
			["Players"] = "Joueurs",
			["Player"] = "Joueur",
			["Executor"] = "Exécuteur",
			["Game"] = "Jeu",
			["Roblox client"] = "Client Roblox",
			["%d messages"] = "%d messages",
			["Follow on"] = "Suivi : oui",
			["Follow off"] = "Suivi : non",
			["Waiting for Roblox output…"] = "En attente de la sortie de Roblox…",
			["[Console display limit: %d bytes not shown; full message retained.]"] = "[Limite d'affichage de la console : %d octets non affichés ; le message complet est conservé.]",
			["History unavailable; new client output will still appear."] = "Historique indisponible ; les nouvelles sorties du client apparaîtront quand même.",
			["Hello world"] = "Hello world",
			["Send your first message to the console."] = "Envoyez votre premier message à la console.",
			["Executor Tester"] = "Testeur d'exécuteur",
			["Check the available runtime functions."] = "Vérifiez les fonctions disponibles de l'environnement.",
			["Infinite yield"] = "Infinite Yield",
			["Open Infinite Yield."] = "Ouvre Infinite Yield.",
			["Nothing to execute"] = "Rien à exécuter",
			["Execution rejected: source is oversized or not valid UTF-8."] = "Exécution refusée : le code est trop volumineux ou n'est pas de l'UTF-8 valide.",
			["Script is already running"] = "Le script est déjà en cours d'exécution",
			["%s is already running"] = "%s est déjà en cours d'exécution",
			["This script requires the host's loadstring and HTTP functions."] = "Ce script nécessite les fonctions loadstring et HTTP de l'hôte.",
			["Host runtime unavailable · see Roblox Console"] = "Environnement hôte indisponible · voir la console Roblox",
			["%s needs a host runtime"] = "%s nécessite un environnement hôte",
			["Execution failed · see Roblox Console"] = "Échec de l'exécution · voir la console Roblox",
			["%s failed to run"] = "Impossible d'exécuter %s",
			["Running %s"] = "Exécution de %s",
			["Running"] = "En cours",
			["Executed %s"] = "%s exécuté",
			["Executed"] = "Exécuté",
			["%s executed"] = "%s exécuté",
			["%s failed · see Console"] = "%s a échoué · voir la console",
			["Search saved scripts"] = "Rechercher dans les scripts enregistrés",
			["No matching scripts"] = "Aucun script correspondant",
			["Saved in this session."] = "Enregistré pendant cette session.",
			["Saved from the editor in this session."] = "Enregistré depuis l'éditeur pendant cette session.",
			["Opened %s"] = "%s ouvert",
			["Local search accepts up to 80 characters / 160 UTF-8 bytes."] = "La recherche locale accepte jusqu'à 80 caractères / 160 octets UTF-8.",
			["Open a script in the editor first"] = "Ouvrez d'abord un script dans l'éditeur",
			["Nothing to save"] = "Rien à enregistrer",
			["Updated %s"] = "%s mis à jour",
			["Saved %s"] = "%s enregistré",
			["RegisterScript expects { id, name, source, handler = function }."] = "RegisterScript attend { id, name, source, handler = function }.",
			["Registered %s"] = "%s inscrit",
			["Script source is not valid UTF-8."] = "Le code du script n'est pas de l'UTF-8 valide.",
			["Script source exceeds the 6 MiB limit."] = "Le code du script dépasse la limite de 6 Mio.",
			["This script has no source."] = "Ce script n'a pas de code.",
			["API page count is invalid."] = "Le nombre de pages de l'API est invalide.",
			["API response has an invalid %s schema."] = "La réponse de l'API a un schéma %s invalide.",
			["API %s must be an array."] = "Le champ %s de l'API doit être un tableau.",
			["Verified"] = "Vérifié",
			["Key"] = "Clé",
			["%s views"] = "%s vues",
			["Search ScriptBlox"] = "Rechercher sur ScriptBlox",
			["Search RobloxScripts"] = "Rechercher sur RobloxScripts",
			["Free scripts from scriptblox.com"] = "Scripts gratuits de scriptblox.com",
			["Scripts from robloxscripts.com"] = "Scripts de robloxscripts.com",
			["Latest"] = "Récents",
			["Top views"] = "Plus vus",
			["Top likes"] = "Plus aimés",
			["No key"] = "Sans clé",
			["Unpatched"] = "Non patché",
			["Newest"] = "Nouveautés",
			["Trending"] = "Tendances",
			["This game"] = "Ce jeu",
			["Script hub"] = "Hub de scripts",
			["Filters"] = "Filtres",
			["Sort"] = "Tri",
			["Only show"] = "Afficher uniquement",
			["Apply"] = "Appliquer",
			["Reset"] = "Réinitialiser",
			["Search"] = "Rechercher",
			["Request failed."] = "La requête a échoué.",
			["Request canceled. Tap Search to retry."] = "Requête annulée. Touchez Rechercher pour réessayer.",
			["game:HttpGet returned no text body."] = "game:HttpGet n'a renvoyé aucun texte.",
			["HTTP response exceeds the 8 MiB limit."] = "La réponse HTTP dépasse la limite de 8 Mio.",
			["Request canceled before the compatibility retry."] = "Requête annulée avant la nouvelle tentative de compatibilité.",
			["game:HttpGet failed: %s"] = "game:HttpGet a échoué : %s",
			["HTTP request failed: %s"] = "La requête HTTP a échoué : %s",
			["HTTP adapter returned an invalid response."] = "L'adaptateur HTTP a renvoyé une réponse invalide.",
			["Rate limited. Wait a moment and try again."] = "Trop de requêtes. Patientez un instant puis réessayez.",
			["HTTP request failed (%s)."] = "La requête HTTP a échoué (%s).",
			["unknown status"] = "statut inconnu",
			["HTTP response has no text body."] = "La réponse HTTP ne contient pas de texte.",
			["This host has no request or game:HttpGet function."] = "Cet hôte n'a ni fonction request ni game:HttpGet.",
			["A request is still finishing. Please wait."] = "Une requête est encore en cours. Veuillez patienter.",
			["Loading…"] = "Chargement…",
			["Request timed out. Retry after the current request finishes."] = "Délai dépassé. Réessayez une fois la requête en cours terminée.",
			["Too large for the editor (%d bytes max). Run still works."] = "Trop volumineux pour l'éditeur (%d octets max). Exécuter fonctionne toujours.",
			["Requested API page is invalid."] = "La page d'API demandée est invalide.",
			["API response is not valid UTF-8."] = "La réponse de l'API n'est pas de l'UTF-8 valide.",
			["API response has an invalid result schema."] = "La réponse de l'API a un schéma de résultats invalide.",
			["API page count changed again. Tap Search to refresh."] = "Le nombre de pages de l'API a encore changé. Touchez Rechercher pour actualiser.",
			["No scripts found. Try fewer filters."] = "Aucun script trouvé. Essayez avec moins de filtres.",
			["Search must be valid text up to 80 characters / 160 UTF-8 bytes."] = "La recherche doit être un texte valide de 80 caractères / 160 octets UTF-8 au maximum.",
			["Background blur"] = "Flou d'arrière-plan",
			["Animations"] = "Animations",
			["Notifications"] = "Notifications",
			["Notifications on"] = "Notifications activées",
			["Streamer mode"] = "Mode streamer",
			["Top bar button"] = "Bouton dans la barre",
			["Drag the Mitvia button anywhere"] = "Faites glisser le bouton Mitvia où vous voulez",
			["Draggable window"] = "Fenêtre déplaçable",
			["Window position"] = "Position de la fenêtre",
			["Center"] = "Centrer",
			["Editor font"] = "Police de l'éditeur",
			["UI Size"] = "Taille de l'interface",
			["FPS cap"] = "Limite de FPS",
			["Server"] = "Serveur",
			["Rejoin"] = "Reconnexion",
			["Server hop"] = "Changer de serveur",
			["Small server"] = "Petit serveur",
			["FPS cap is not supported by this executor"] = "Cet exécuteur ne prend pas en charge la limite de FPS",
			["Rejoining…"] = "Reconnexion…",
			["Looking for a server…"] = "Recherche d'un serveur…",
			["Joining server…"] = "Connexion au serveur…",
			["No other server found"] = "Aucun autre serveur trouvé",
			["Server list unavailable"] = "Liste des serveurs indisponible",
			["Teleport failed"] = "Échec de la téléportation",
			["Home"] = "Accueil",
			["Welcome to Mitvia"] = "Bienvenue sur Mitvia",
			["This tour shows where everything is. It has 7 stops."] = "Cette visite montre où tout se trouve. Elle compte 7 étapes.",
			["Jump to any page, run a quick script in one tap and watch your FPS, ping and player count."] = "Accédez à n'importe quelle page, lancez un script rapide d'un seul geste et suivez vos FPS, votre ping et le nombre de joueurs.",
			["Write or paste a script here. Use + for another tab, tap a tab to rename it, then press Run."] = "Écrivez ou collez un script ici. Utilisez + pour un autre onglet, touchez un onglet pour le renommer, puis appuyez sur Exécuter.",
			["Your saved scripts are under Local. ScriptBlox and RobloxScripts search thousands more. Use Filters to narrow the results."] = "Vos scripts enregistrés sont dans Local. ScriptBlox et RobloxScripts en proposent des milliers d'autres. Utilisez Filtres pour affiner les résultats.",
			["Everything the game and your scripts print shows up here, including errors."] = "Tout ce que le jeu et vos scripts affichent apparaît ici, y compris les erreurs.",
			["Change the language and interface size here. Scroll down for Anti-AFK, the FPS cap and server tools."] = "Changez la langue et la taille de l'interface ici. Faites défiler vers le bas pour l'Anti-AFK, la limite de FPS et les outils serveur.",
			["Show and hide"] = "Afficher et masquer",
			["Tap the Mitvia button at any time to hide this window or bring it back. The tour ends here."] = "Touchez le bouton Mitvia à tout moment pour masquer cette fenêtre ou la rouvrir. La visite se termine ici.",
			["Skip"] = "Passer",
			["Next"] = "Suivant",
			["Done"] = "Terminé",
			["Quick tour"] = "Visite rapide",
			["Start"] = "Démarrer",
			["Enter your key to continue"] = "Saisissez votre clé pour continuer",
			["Paste your key"] = "Collez votre clé",
			["Get key"] = "Obtenir une clé",
			["Verify"] = "Vérifier",
			["Checking key…"] = "Vérification de la clé…",
			["Invalid key"] = "Clé invalide",
			["Key accepted"] = "Clé acceptée",
			["Key link copied"] = "Lien de la clé copié",
			["Enter a key first"] = "Saisissez d'abord une clé",
			["Could not check the key"] = "Impossible de vérifier la clé",
			["Choose your language"] = "Choisissez votre langue",
			["Language"] = "Langue",
			["Hidden"] = "Masqué",
			["Loading icons"] = "Chargement des icônes",
			["Preparing editor"] = "Préparation de l'éditeur",
			["Connecting console"] = "Connexion de la console",
			["Ready"] = "Prêt",
			["Save console"] = "Enregistrer la console",
			["These logs will be saved in the Workspace folder as: Mitvia -> Console"] = "Ces journaux seront enregistrés dans le dossier Workspace sous : Mitvia -> Console",
			["Proceed"] = "Continuer",
			["Close"] = "Fermer",
			["Save all"] = "Tout enregistrer",
			["Console saved · %s"] = "Console enregistrée · %s",
			["Saving files is unavailable on this executor"] = "L'enregistrement de fichiers n'est pas disponible sur cet exécuteur",
			["Nothing to save yet"] = "Rien à enregistrer pour l'instant",
			["Restore"] = "Restaurer",
			["Saved script"] = "Script enregistré",
			["Saved"] = "Enregistrés",
			["Favorites"] = "Favoris",
			["Recent"] = "Récents",
			["Deleted %s"] = "%s supprimé",
			["Added to favorites"] = "Ajouté aux favoris",
			["Removed from favorites"] = "Retiré des favoris",
			["Run it once before adding it to favorites"] = "Exécutez-le une fois avant de l'ajouter aux favoris",
			["Too large to save"] = "Trop volumineux pour être enregistré",
			["Nothing to undo"] = "Rien à annuler",
			["Nothing to redo"] = "Rien à rétablir",
			["Undone"] = "Annulé",
			["Redone"] = "Rétabli",
			["Script copied"] = "Script copié",
			["Clipboard is unavailable on this executor"] = "Le presse-papiers n'est pas disponible sur cet exécuteur",
			["Nothing to copy"] = "Rien à copier",
			["All"] = "Tout",
			["Errors"] = "Erreurs",
			["Warnings"] = "Avertissements",
			["Output"] = "Sortie",
			["Copy all"] = "Tout copier",
			["Line copied"] = "Ligne copiée",
			["Console copied"] = "Console copiée",
		},
		pl = {
			["[Unprintable value]"] = "[Wartość niedrukowalna]",
			["[%d bytes omitted from this label]"] = "[pominięto %d bajtów w tej etykiecie]",
			["[hidden]"] = "[ukryte]",
			["Script %d"] = "Skrypt %d",
			["No scripts open"] = "Brak otwartych skryptów",
			["Create a tab to start editing."] = "Utwórz kartę, aby zacząć edycję.",
			["New script"] = "Nowy skrypt",
			["Import rejected: native editor accepts at most %d UTF-8 bytes; current script preserved."] = "Import odrzucony: edytor przyjmuje maks. %d bajtów UTF-8; bieżący skrypt zachowano.",
			["Import rejected: source is not valid UTF-8; current script preserved."] = "Import odrzucony: źródło nie jest poprawnym UTF-8; bieżący skrypt zachowano.",
			["Renamed to %s"] = "Zmieniono nazwę na %s",
			["New script · tap its tab to rename"] = "Nowy skrypt · dotknij karty, aby zmienić nazwę",
			["Save"] = "Zapisz",
			["Paste"] = "Wklej",
			["Clear"] = "Wyczyść",
			["Run"] = "Uruchom",
			["Edit"] = "Edytuj",
			["Reading clipboard…"] = "Odczytywanie schowka…",
			["Clipboard read timed out; current script preserved."] = "Przekroczono czas odczytu schowka; bieżący skrypt zachowano.",
			["Clipboard read failed; current script preserved."] = "Nie udało się odczytać schowka; bieżący skrypt zachowano.",
			["Use your Android keyboard's Paste action in this editor."] = "Użyj opcji Wklej na klawiaturze Androida w tym edytorze.",
			["Clipboard rejected: host must return text; current script preserved."] = "Schowek odrzucony: host musi zwrócić tekst; bieżący skrypt zachowano.",
			["Clipboard rejected: text is not valid UTF-8; current script preserved."] = "Schowek odrzucony: tekst nie jest poprawnym UTF-8; bieżący skrypt zachowano.",
			["Paste rejected: result exceeds %d UTF-8 bytes. Current script preserved."] = "Wklejenie odrzucone: wynik przekracza %d bajtów UTF-8. Bieżący skrypt zachowano.",
			["Paste rejected: selection splits a UTF-8 character. Current script preserved."] = "Wklejenie odrzucone: zaznaczenie rozdziela znak UTF-8. Bieżący skrypt zachowano.",
			["Inserted %d clipboard bytes"] = "Wstawiono %d bajtów ze schowka",
			["Editor cleared"] = "Edytor wyczyszczony",
			["Welcome back"] = "Witaj ponownie",
			["Welcome back, %s"] = "Witaj ponownie, %s",
			["Editor"] = "Edytor",
			["Scripts"] = "Skrypty",
			["Console"] = "Konsola",
			["Settings"] = "Ustawienia",
			["Quick scripts"] = "Szybkie skrypty",
			["Players"] = "Gracze",
			["Player"] = "Gracz",
			["Game"] = "Gra",
			["Roblox client"] = "Klient Roblox",
			["%d messages"] = "Wiadomości: %d",
			["Follow on"] = "Śledzenie: wł.",
			["Follow off"] = "Śledzenie: wył.",
			["Waiting for Roblox output…"] = "Oczekiwanie na dane wyjściowe Roblox…",
			["[Console display limit: %d bytes not shown; full message retained.]"] = "[Limit wyświetlania konsoli: nie pokazano %d bajtów; pełna wiadomość została zachowana.]",
			["History unavailable; new client output will still appear."] = "Historia niedostępna; nowe komunikaty klienta nadal będą się pojawiać.",
			["Hello world"] = "Witaj, świecie",
			["Send your first message to the console."] = "Wyślij pierwszą wiadomość do konsoli.",
			["Executor Tester"] = "Tester executora",
			["Check the available runtime functions."] = "Sprawdź dostępne funkcje środowiska.",
			["Infinite yield"] = "Infinite Yield",
			["Open Infinite Yield."] = "Otwórz Infinite Yield.",
			["Nothing to execute"] = "Nie ma czego uruchomić",
			["Execution rejected: source is oversized or not valid UTF-8."] = "Uruchomienie odrzucone: źródło jest za duże lub nie jest poprawnym UTF-8.",
			["Script is already running"] = "Skrypt jest już uruchomiony",
			["%s is already running"] = "%s jest już uruchomiony",
			["This script requires the host's loadstring and HTTP functions."] = "Ten skrypt wymaga funkcji loadstring i HTTP hosta.",
			["Host runtime unavailable · see Roblox Console"] = "Środowisko hosta niedostępne · zobacz konsolę Roblox",
			["%s needs a host runtime"] = "%s wymaga środowiska hosta",
			["Execution failed · see Roblox Console"] = "Błąd wykonania · zobacz konsolę Roblox",
			["%s failed to run"] = "Nie udało się uruchomić: %s",
			["Running %s"] = "Uruchamianie: %s",
			["Running"] = "Działa",
			["Executed %s"] = "Wykonano: %s",
			["Executed"] = "Wykonano",
			["%s executed"] = "Wykonano: %s",
			["%s failed · see Console"] = "Błąd: %s · zobacz konsolę",
			["Search saved scripts"] = "Szukaj zapisanych skryptów",
			["No matching scripts"] = "Brak pasujących skryptów",
			["Saved in this session."] = "Zapisano w tej sesji.",
			["Saved from the editor in this session."] = "Zapisano z edytora w tej sesji.",
			["Opened %s"] = "Otwarto: %s",
			["Local search accepts up to 80 characters / 160 UTF-8 bytes."] = "Wyszukiwanie lokalne przyjmuje do 80 znaków / 160 bajtów UTF-8.",
			["Open a script in the editor first"] = "Najpierw otwórz skrypt w edytorze",
			["Nothing to save"] = "Nie ma czego zapisać",
			["Updated %s"] = "Zaktualizowano: %s",
			["Saved %s"] = "Zapisano: %s",
			["RegisterScript expects { id, name, source, handler = function }."] = "RegisterScript oczekuje { id, name, source, handler = function }.",
			["Registered %s"] = "Zarejestrowano: %s",
			["Script source is not valid UTF-8."] = "Źródło skryptu nie jest poprawnym UTF-8.",
			["Script source exceeds the 6 MiB limit."] = "Źródło skryptu przekracza limit 6 MiB.",
			["This script has no source."] = "Ten skrypt nie ma kodu źródłowego.",
			["API page count is invalid."] = "Liczba stron z API jest nieprawidłowa.",
			["API response has an invalid %s schema."] = "Odpowiedź API ma nieprawidłowy schemat %s.",
			["API %s must be an array."] = "Pole %s z API musi być tablicą.",
			["Verified"] = "Zweryfikowane",
			["Key"] = "Klucz",
			["%s views"] = "%s wyśw.",
			["Search ScriptBlox"] = "Szukaj w ScriptBlox",
			["Search RobloxScripts"] = "Szukaj w RobloxScripts",
			["Free scripts from scriptblox.com"] = "Darmowe skrypty ze scriptblox.com",
			["Scripts from robloxscripts.com"] = "Skrypty z robloxscripts.com",
			["Latest"] = "Najnowsze",
			["Top views"] = "Najwięcej wyświetleń",
			["Top likes"] = "Najwięcej polubień",
			["No key"] = "Bez klucza",
			["Universal"] = "Uniwersalne",
			["Unpatched"] = "Niezałatane",
			["Newest"] = "Najnowsze",
			["Trending"] = "Popularne",
			["This game"] = "Ta gra",
			["Script hub"] = "Hub skryptów",
			["Filters"] = "Filtry",
			["Sort"] = "Sortowanie",
			["Only show"] = "Pokaż tylko",
			["Apply"] = "Zastosuj",
			["Reset"] = "Resetuj",
			["Local"] = "Lokalne",
			["Search"] = "Szukaj",
			["Request failed."] = "Żądanie nie powiodło się.",
			["Request canceled. Tap Search to retry."] = "Żądanie anulowane. Dotknij Szukaj, aby spróbować ponownie.",
			["game:HttpGet returned no text body."] = "game:HttpGet nie zwróciło treści tekstowej.",
			["HTTP response exceeds the 8 MiB limit."] = "Odpowiedź HTTP przekracza limit 8 MiB.",
			["Request canceled before the compatibility retry."] = "Żądanie anulowano przed ponowną próbą w trybie zgodności.",
			["game:HttpGet failed: %s"] = "Błąd game:HttpGet: %s",
			["HTTP request failed: %s"] = "Żądanie HTTP nie powiodło się: %s",
			["HTTP adapter returned an invalid response."] = "Adapter HTTP zwrócił nieprawidłową odpowiedź.",
			["Rate limited. Wait a moment and try again."] = "Limit żądań. Poczekaj chwilę i spróbuj ponownie.",
			["HTTP request failed (%s)."] = "Żądanie HTTP nie powiodło się (%s).",
			["unknown status"] = "nieznany status",
			["HTTP response has no text body."] = "Odpowiedź HTTP nie ma treści tekstowej.",
			["This host has no request or game:HttpGet function."] = "Ten host nie ma funkcji request ani game:HttpGet.",
			["A request is still finishing. Please wait."] = "Poprzednie żądanie jeszcze trwa. Poczekaj.",
			["Loading…"] = "Ładowanie…",
			["Request timed out. Retry after the current request finishes."] = "Przekroczono czas żądania. Spróbuj ponownie, gdy bieżące żądanie się zakończy.",
			["Too large for the editor (%d bytes max). Run still works."] = "Za duży dla edytora (maks. %d bajtów). Uruchamianie nadal działa.",
			["Requested API page is invalid."] = "Żądana strona API jest nieprawidłowa.",
			["API response is not valid UTF-8."] = "Odpowiedź API nie jest poprawnym UTF-8.",
			["API response has an invalid result schema."] = "Odpowiedź API ma nieprawidłowy schemat wyników.",
			["API page count changed again. Tap Search to refresh."] = "Liczba stron API znów się zmieniła. Dotknij Szukaj, aby odświeżyć.",
			["No scripts found. Try fewer filters."] = "Nie znaleziono skryptów. Spróbuj użyć mniej filtrów.",
			["Search must be valid text up to 80 characters / 160 UTF-8 bytes."] = "Wyszukiwany tekst musi być poprawny i mieć do 80 znaków / 160 bajtów UTF-8.",
			["Background blur"] = "Rozmycie tła",
			["Animations"] = "Animacje",
			["Notifications"] = "Powiadomienia",
			["Notifications on"] = "Powiadomienia włączone",
			["Streamer mode"] = "Tryb streamera",
			["Top bar button"] = "Przycisk na górnym pasku",
			["Drag the Mitvia button anywhere"] = "Przeciągnij przycisk Mitvia w dowolne miejsce",
			["Draggable window"] = "Przeciągane okno",
			["Window position"] = "Pozycja okna",
			["Center"] = "Wyśrodkuj",
			["Editor font"] = "Czcionka edytora",
			["UI Size"] = "Rozmiar interfejsu",
			["FPS cap"] = "Limit FPS",
			["Server"] = "Serwer",
			["Rejoin"] = "Dołącz ponownie",
			["Server hop"] = "Zmień serwer",
			["Small server"] = "Mały serwer",
			["FPS cap is not supported by this executor"] = "Ten executor nie obsługuje limitu FPS",
			["Rejoining…"] = "Ponowne dołączanie…",
			["Looking for a server…"] = "Szukanie serwera…",
			["Joining server…"] = "Dołączanie do serwera…",
			["No other server found"] = "Nie znaleziono innego serwera",
			["Server list unavailable"] = "Lista serwerów niedostępna",
			["Teleport failed"] = "Teleportacja nie powiodła się",
			["Home"] = "Strona główna",
			["Welcome to Mitvia"] = "Witaj w Mitvia",
			["This tour shows where everything is. It has 7 stops."] = "Ten przewodnik pokaże, gdzie co jest. Ma 7 przystanków.",
			["Jump to any page, run a quick script in one tap and watch your FPS, ping and player count."] = "Przejdź do dowolnej strony, uruchom szybki skrypt jednym dotknięciem i śledź FPS, ping oraz liczbę graczy.",
			["Write or paste a script here. Use + for another tab, tap a tab to rename it, then press Run."] = "Napisz lub wklej tutaj skrypt. Użyj +, aby dodać kartę, dotknij karty, aby zmienić jej nazwę, a potem naciśnij Uruchom.",
			["Your saved scripts are under Local. ScriptBlox and RobloxScripts search thousands more. Use Filters to narrow the results."] = "Zapisane skrypty znajdziesz w zakładce Lokalne. ScriptBlox i RobloxScripts przeszukują tysiące kolejnych. Zawęź wyniki przyciskiem Filtry.",
			["Everything the game and your scripts print shows up here, including errors."] = "Tutaj pojawia się wszystko, co wypisuje gra i twoje skrypty, łącznie z błędami.",
			["Change the language and interface size here. Scroll down for Anti-AFK, the FPS cap and server tools."] = "Tutaj zmienisz język i rozmiar interfejsu. Przewiń w dół, aby znaleźć Anti-AFK, limit FPS i narzędzia serwera.",
			["Show and hide"] = "Pokaż i ukryj",
			["Tap the Mitvia button at any time to hide this window or bring it back. The tour ends here."] = "Dotknij przycisku Mitvia w dowolnej chwili, aby ukryć to okno lub je przywrócić. To koniec przewodnika.",
			["Skip"] = "Pomiń",
			["Next"] = "Dalej",
			["Done"] = "Gotowe",
			["Quick tour"] = "Szybki przewodnik",
			["Enter your key to continue"] = "Wpisz klucz, aby kontynuować",
			["Paste your key"] = "Wklej swój klucz",
			["Get key"] = "Zdobądź klucz",
			["Verify"] = "Sprawdź",
			["Checking key…"] = "Sprawdzanie klucza…",
			["Invalid key"] = "Nieprawidłowy klucz",
			["Key accepted"] = "Klucz zaakceptowany",
			["Key link copied"] = "Skopiowano link do klucza",
			["Enter a key first"] = "Najpierw wpisz klucz",
			["Could not check the key"] = "Nie udało się sprawdzić klucza",
			["Choose your language"] = "Wybierz język",
			["Language"] = "Język",
			["Hidden"] = "Ukryte",
			["Loading icons"] = "Ładowanie ikon",
			["Preparing editor"] = "Przygotowywanie edytora",
			["Connecting console"] = "Łączenie z konsolą",
			["Ready"] = "Gotowe",
		},
		de = {
			["[Unprintable value]"] = "[Nicht darstellbarer Wert]",
			["[%d bytes omitted from this label]"] = "[%d Bytes in diesem Feld ausgelassen]",
			["[hidden]"] = "[verborgen]",
			["Script %d"] = "Skript %d",
			["No scripts open"] = "Keine Skripte geöffnet",
			["Create a tab to start editing."] = "Erstelle einen Tab, um loszulegen.",
			["New script"] = "Neues Skript",
			["Import rejected: native editor accepts at most %d UTF-8 bytes; current script preserved."] = "Import abgelehnt: Der Editor akzeptiert höchstens %d UTF-8-Bytes; aktuelles Skript bleibt erhalten.",
			["Import rejected: source is not valid UTF-8; current script preserved."] = "Import abgelehnt: Quelltext ist kein gültiges UTF-8; aktuelles Skript bleibt erhalten.",
			["Renamed to %s"] = "Umbenannt in %s",
			["New script · tap its tab to rename"] = "Neues Skript · Tab antippen zum Umbenennen",
			["Save"] = "Speichern",
			["Paste"] = "Einfügen",
			["Clear"] = "Leeren",
			["Run"] = "Ausführen",
			["Edit"] = "Bearbeiten",
			["Reading clipboard…"] = "Zwischenablage wird gelesen…",
			["Clipboard read timed out; current script preserved."] = "Zeitüberschreitung beim Lesen der Zwischenablage; aktuelles Skript bleibt erhalten.",
			["Clipboard read failed; current script preserved."] = "Zwischenablage konnte nicht gelesen werden; aktuelles Skript bleibt erhalten.",
			["Use your Android keyboard's Paste action in this editor."] = "Nutze in diesem Editor die Einfügen-Funktion deiner Android-Tastatur.",
			["Clipboard rejected: host must return text; current script preserved."] = "Zwischenablage abgelehnt: Der Host muss Text zurückgeben; aktuelles Skript bleibt erhalten.",
			["Clipboard rejected: text is not valid UTF-8; current script preserved."] = "Zwischenablage abgelehnt: Text ist kein gültiges UTF-8; aktuelles Skript bleibt erhalten.",
			["Paste rejected: result exceeds %d UTF-8 bytes. Current script preserved."] = "Einfügen abgelehnt: Ergebnis überschreitet %d UTF-8-Bytes. Aktuelles Skript bleibt erhalten.",
			["Paste rejected: selection splits a UTF-8 character. Current script preserved."] = "Einfügen abgelehnt: Die Auswahl teilt ein UTF-8-Zeichen. Aktuelles Skript bleibt erhalten.",
			["Inserted %d clipboard bytes"] = "%d Bytes aus der Zwischenablage eingefügt",
			["Editor cleared"] = "Editor geleert",
			["Welcome back"] = "Willkommen zurück",
			["Welcome back, %s"] = "Willkommen zurück, %s",
			["Scripts"] = "Skripte",
			["Console"] = "Konsole",
			["Settings"] = "Einstellungen",
			["Quick scripts"] = "Schnellskripte",
			["Players"] = "Spieler",
			["Player"] = "Spieler",
			["Game"] = "Spiel",
			["Roblox client"] = "Roblox-Client",
			["%d messages"] = "Nachrichten: %d",
			["Follow on"] = "Folgen: an",
			["Follow off"] = "Folgen: aus",
			["Waiting for Roblox output…"] = "Warte auf Roblox-Ausgabe…",
			["[Console display limit: %d bytes not shown; full message retained.]"] = "[Anzeigelimit der Konsole: %d Bytes nicht angezeigt; vollständige Nachricht bleibt erhalten.]",
			["History unavailable; new client output will still appear."] = "Verlauf nicht verfügbar; neue Client-Ausgaben erscheinen weiterhin.",
			["Hello world"] = "Hallo Welt",
			["Send your first message to the console."] = "Sende deine erste Nachricht an die Konsole.",
			["Executor Tester"] = "Executor-Tester",
			["Check the available runtime functions."] = "Prüfe die verfügbaren Laufzeitfunktionen.",
			["Infinite yield"] = "Infinite Yield",
			["Open Infinite Yield."] = "Infinite Yield öffnen.",
			["Nothing to execute"] = "Nichts auszuführen",
			["Execution rejected: source is oversized or not valid UTF-8."] = "Ausführung abgelehnt: Quelltext ist zu groß oder kein gültiges UTF-8.",
			["Script is already running"] = "Skript läuft bereits",
			["%s is already running"] = "%s läuft bereits",
			["This script requires the host's loadstring and HTTP functions."] = "Dieses Skript benötigt die loadstring- und HTTP-Funktionen des Hosts.",
			["Host runtime unavailable · see Roblox Console"] = "Host-Laufzeit nicht verfügbar · siehe Roblox-Konsole",
			["%s needs a host runtime"] = "%s benötigt eine Host-Laufzeit",
			["Execution failed · see Roblox Console"] = "Ausführung fehlgeschlagen · siehe Roblox-Konsole",
			["%s failed to run"] = "%s konnte nicht ausgeführt werden",
			["Running %s"] = "%s wird ausgeführt",
			["Running"] = "Läuft",
			["Executed %s"] = "%s ausgeführt",
			["Executed"] = "Ausgeführt",
			["%s executed"] = "%s ausgeführt",
			["%s failed · see Console"] = "%s fehlgeschlagen · siehe Konsole",
			["Search saved scripts"] = "Gespeicherte Skripte durchsuchen",
			["No matching scripts"] = "Keine passenden Skripte",
			["Saved in this session."] = "In dieser Sitzung gespeichert.",
			["Saved from the editor in this session."] = "In dieser Sitzung aus dem Editor gespeichert.",
			["Opened %s"] = "%s geöffnet",
			["Local search accepts up to 80 characters / 160 UTF-8 bytes."] = "Die lokale Suche akzeptiert bis zu 80 Zeichen / 160 UTF-8-Bytes.",
			["Open a script in the editor first"] = "Öffne zuerst ein Skript im Editor",
			["Nothing to save"] = "Nichts zu speichern",
			["Updated %s"] = "%s aktualisiert",
			["Saved %s"] = "%s gespeichert",
			["RegisterScript expects { id, name, source, handler = function }."] = "RegisterScript erwartet { id, name, source, handler = function }.",
			["Registered %s"] = "%s registriert",
			["Script source is not valid UTF-8."] = "Der Skript-Quelltext ist kein gültiges UTF-8.",
			["Script source exceeds the 6 MiB limit."] = "Der Skript-Quelltext überschreitet das Limit von 6 MiB.",
			["This script has no source."] = "Dieses Skript hat keinen Quelltext.",
			["API page count is invalid."] = "Die Seitenanzahl der API ist ungültig.",
			["API response has an invalid %s schema."] = "Die API-Antwort hat ein ungültiges %s-Schema.",
			["API %s must be an array."] = "Das API-Feld %s muss ein Array sein.",
			["Verified"] = "Verifiziert",
			["%s views"] = "%s Aufrufe",
			["Search ScriptBlox"] = "ScriptBlox durchsuchen",
			["Search RobloxScripts"] = "RobloxScripts durchsuchen",
			["Free scripts from scriptblox.com"] = "Kostenlose Skripte von scriptblox.com",
			["Scripts from robloxscripts.com"] = "Skripte von robloxscripts.com",
			["Latest"] = "Neueste",
			["Top views"] = "Meiste Aufrufe",
			["Top likes"] = "Meiste Likes",
			["No key"] = "Ohne Key",
			["Universal"] = "Universell",
			["Unpatched"] = "Ungepatcht",
			["Newest"] = "Neueste",
			["Trending"] = "Im Trend",
			["This game"] = "Dieses Spiel",
			["Script hub"] = "Skript-Hub",
			["Filters"] = "Filter",
			["Sort"] = "Sortierung",
			["Only show"] = "Nur anzeigen",
			["Apply"] = "Anwenden",
			["Reset"] = "Zurücksetzen",
			["Local"] = "Lokal",
			["Search"] = "Suchen",
			["Request failed."] = "Anfrage fehlgeschlagen.",
			["Request canceled. Tap Search to retry."] = "Anfrage abgebrochen. Tippe auf Suchen, um es erneut zu versuchen.",
			["game:HttpGet returned no text body."] = "game:HttpGet hat keinen Textinhalt zurückgegeben.",
			["HTTP response exceeds the 8 MiB limit."] = "Die HTTP-Antwort überschreitet das Limit von 8 MiB.",
			["Request canceled before the compatibility retry."] = "Anfrage vor dem Kompatibilitäts-Wiederholungsversuch abgebrochen.",
			["game:HttpGet failed: %s"] = "game:HttpGet fehlgeschlagen: %s",
			["HTTP request failed: %s"] = "HTTP-Anfrage fehlgeschlagen: %s",
			["HTTP adapter returned an invalid response."] = "Der HTTP-Adapter hat eine ungültige Antwort zurückgegeben.",
			["Rate limited. Wait a moment and try again."] = "Anfragelimit erreicht. Warte kurz und versuche es erneut.",
			["HTTP request failed (%s)."] = "HTTP-Anfrage fehlgeschlagen (%s).",
			["unknown status"] = "unbekannter Status",
			["HTTP response has no text body."] = "Die HTTP-Antwort hat keinen Textinhalt.",
			["This host has no request or game:HttpGet function."] = "Dieser Host hat weder eine request- noch eine game:HttpGet-Funktion.",
			["A request is still finishing. Please wait."] = "Eine Anfrage läuft noch. Bitte warten.",
			["Loading…"] = "Wird geladen…",
			["Request timed out. Retry after the current request finishes."] = "Zeitüberschreitung der Anfrage. Versuche es erneut, sobald die aktuelle Anfrage beendet ist.",
			["Too large for the editor (%d bytes max). Run still works."] = "Zu groß für den Editor (max. %d Bytes). Ausführen funktioniert weiterhin.",
			["Requested API page is invalid."] = "Die angeforderte API-Seite ist ungültig.",
			["API response is not valid UTF-8."] = "Die API-Antwort ist kein gültiges UTF-8.",
			["API response has an invalid result schema."] = "Die API-Antwort hat ein ungültiges Ergebnisschema.",
			["API page count changed again. Tap Search to refresh."] = "Die Seitenanzahl der API hat sich erneut geändert. Tippe auf Suchen, um zu aktualisieren.",
			["No scripts found. Try fewer filters."] = "Keine Skripte gefunden. Versuche es mit weniger Filtern.",
			["Search must be valid text up to 80 characters / 160 UTF-8 bytes."] = "Die Suche muss gültiger Text mit bis zu 80 Zeichen / 160 UTF-8-Bytes sein.",
			["Background blur"] = "Hintergrundunschärfe",
			["Animations"] = "Animationen",
			["Notifications"] = "Benachrichtigungen",
			["Notifications on"] = "Benachrichtigungen an",
			["Streamer mode"] = "Streamer-Modus",
			["Top bar button"] = "Button in oberer Leiste",
			["Drag the Mitvia button anywhere"] = "Ziehe den Mitvia-Button an eine beliebige Stelle",
			["Draggable window"] = "Verschiebbares Fenster",
			["Window position"] = "Fensterposition",
			["Center"] = "Zentrieren",
			["Editor font"] = "Editor-Schrift",
			["UI Size"] = "Oberflächengröße",
			["FPS cap"] = "FPS-Limit",
			["Rejoin"] = "Neu beitreten",
			["Server hop"] = "Server wechseln",
			["Small server"] = "Kleiner Server",
			["FPS cap is not supported by this executor"] = "Dieser Executor unterstützt kein FPS-Limit",
			["Rejoining…"] = "Trete erneut bei…",
			["Looking for a server…"] = "Suche Server…",
			["Joining server…"] = "Trete Server bei…",
			["No other server found"] = "Kein anderer Server gefunden",
			["Server list unavailable"] = "Serverliste nicht verfügbar",
			["Teleport failed"] = "Teleport fehlgeschlagen",
			["Home"] = "Startseite",
			["Welcome to Mitvia"] = "Willkommen bei Mitvia",
			["This tour shows where everything is. It has 7 stops."] = "Diese Tour zeigt dir, wo alles ist. Sie hat 7 Stationen.",
			["Jump to any page, run a quick script in one tap and watch your FPS, ping and player count."] = "Springe zu jeder Seite, starte ein Schnellskript mit einem Tippen und behalte FPS, Ping und Spielerzahl im Blick.",
			["Write or paste a script here. Use + for another tab, tap a tab to rename it, then press Run."] = "Schreibe oder füge hier ein Skript ein. Mit + öffnest du einen weiteren Tab, ein Tippen auf den Tab benennt ihn um, dann drücke Ausführen.",
			["Your saved scripts are under Local. ScriptBlox and RobloxScripts search thousands more. Use Filters to narrow the results."] = "Deine gespeicherten Skripte findest du unter Lokal. ScriptBlox und RobloxScripts durchsuchen Tausende weitere. Mit Filter grenzt du die Ergebnisse ein.",
			["Everything the game and your scripts print shows up here, including errors."] = "Hier erscheint alles, was das Spiel und deine Skripte ausgeben, einschließlich Fehlern.",
			["Change the language and interface size here. Scroll down for Anti-AFK, the FPS cap and server tools."] = "Hier änderst du Sprache und Oberflächengröße. Scrolle nach unten für Anti-AFK, das FPS-Limit und die Server-Werkzeuge.",
			["Show and hide"] = "Ein- und ausblenden",
			["Tap the Mitvia button at any time to hide this window or bring it back. The tour ends here."] = "Tippe jederzeit auf den Mitvia-Button, um dieses Fenster auszublenden oder zurückzuholen. Die Tour endet hier.",
			["Skip"] = "Überspringen",
			["Next"] = "Weiter",
			["Done"] = "Fertig",
			["Quick tour"] = "Kurze Tour",
			["Start"] = "Starten",
			["Enter your key to continue"] = "Gib deinen Key ein, um fortzufahren",
			["Paste your key"] = "Key einfügen",
			["Get key"] = "Key holen",
			["Verify"] = "Prüfen",
			["Checking key…"] = "Key wird geprüft…",
			["Invalid key"] = "Ungültiger Key",
			["Key accepted"] = "Key akzeptiert",
			["Key link copied"] = "Key-Link kopiert",
			["Enter a key first"] = "Gib zuerst einen Key ein",
			["Could not check the key"] = "Key konnte nicht geprüft werden",
			["Choose your language"] = "Sprache wählen",
			["Language"] = "Sprache",
			["Hidden"] = "Verborgen",
			["Loading icons"] = "Symbole werden geladen",
			["Preparing editor"] = "Editor wird vorbereitet",
			["Connecting console"] = "Konsole wird verbunden",
			["Ready"] = "Bereit",
		},
		es = {
			["[Unprintable value]"] = "[Valor no imprimible]",
			["[%d bytes omitted from this label]"] = "[%d bytes omitidos en esta etiqueta]",
			["[hidden]"] = "[oculto]",
			["No scripts open"] = "No hay scripts abiertos",
			["Create a tab to start editing."] = "Crea una pestaña para empezar a editar.",
			["New script"] = "Nuevo script",
			["Import rejected: native editor accepts at most %d UTF-8 bytes; current script preserved."] = "Importación rechazada: el editor admite como máximo %d bytes UTF-8; se conservó el script actual.",
			["Import rejected: source is not valid UTF-8; current script preserved."] = "Importación rechazada: el código no es UTF-8 válido; se conservó el script actual.",
			["Renamed to %s"] = "Renombrado a %s",
			["New script · tap its tab to rename"] = "Nuevo script · toca su pestaña para renombrarlo",
			["Save"] = "Guardar",
			["Paste"] = "Pegar",
			["Clear"] = "Limpiar",
			["Run"] = "Ejecutar",
			["Edit"] = "Editar",
			["Reading clipboard…"] = "Leyendo el portapapeles…",
			["Clipboard read timed out; current script preserved."] = "Se agotó el tiempo de lectura del portapapeles; se conservó el script actual.",
			["Clipboard read failed; current script preserved."] = "No se pudo leer el portapapeles; se conservó el script actual.",
			["Use your Android keyboard's Paste action in this editor."] = "Usa la acción Pegar del teclado de Android en este editor.",
			["Clipboard rejected: host must return text; current script preserved."] = "Portapapeles rechazado: el host debe devolver texto; se conservó el script actual.",
			["Clipboard rejected: text is not valid UTF-8; current script preserved."] = "Portapapeles rechazado: el texto no es UTF-8 válido; se conservó el script actual.",
			["Paste rejected: result exceeds %d UTF-8 bytes. Current script preserved."] = "Pegado rechazado: el resultado supera los %d bytes UTF-8. Se conservó el script actual.",
			["Paste rejected: selection splits a UTF-8 character. Current script preserved."] = "Pegado rechazado: la selección divide un carácter UTF-8. Se conservó el script actual.",
			["Inserted %d clipboard bytes"] = "Se insertaron %d bytes del portapapeles",
			["Editor cleared"] = "Editor limpiado",
			["Welcome back"] = "Bienvenido de nuevo",
			["Welcome back, %s"] = "Bienvenido de nuevo, %s",
			["Console"] = "Consola",
			["Settings"] = "Ajustes",
			["Quick scripts"] = "Scripts rápidos",
			["Players"] = "Jugadores",
			["Player"] = "Jugador",
			["Executor"] = "Ejecutor",
			["Game"] = "Juego",
			["Roblox client"] = "Cliente de Roblox",
			["%d messages"] = "Mensajes: %d",
			["Follow on"] = "Seguir: sí",
			["Follow off"] = "Seguir: no",
			["Waiting for Roblox output…"] = "Esperando la salida de Roblox…",
			["[Console display limit: %d bytes not shown; full message retained.]"] = "[Límite de la consola: %d bytes no mostrados; el mensaje completo se conserva.]",
			["History unavailable; new client output will still appear."] = "Historial no disponible; la nueva salida del cliente seguirá apareciendo.",
			["Hello world"] = "Hola mundo",
			["Send your first message to the console."] = "Envía tu primer mensaje a la consola.",
			["Executor Tester"] = "Probador del ejecutor",
			["Check the available runtime functions."] = "Comprueba las funciones disponibles del entorno.",
			["Infinite yield"] = "Infinite Yield",
			["Open Infinite Yield."] = "Abre Infinite Yield.",
			["Nothing to execute"] = "No hay nada que ejecutar",
			["Execution rejected: source is oversized or not valid UTF-8."] = "Ejecución rechazada: el código es demasiado grande o no es UTF-8 válido.",
			["Script is already running"] = "El script ya se está ejecutando",
			["%s is already running"] = "%s ya se está ejecutando",
			["This script requires the host's loadstring and HTTP functions."] = "Este script requiere las funciones loadstring y HTTP del host.",
			["Host runtime unavailable · see Roblox Console"] = "Entorno del host no disponible · consulta la consola de Roblox",
			["%s needs a host runtime"] = "%s necesita un entorno del host",
			["Execution failed · see Roblox Console"] = "Error de ejecución · consulta la consola de Roblox",
			["%s failed to run"] = "No se pudo ejecutar %s",
			["Running %s"] = "Ejecutando %s",
			["Running"] = "Ejecutando",
			["Executed %s"] = "Se ejecutó %s",
			["Executed"] = "Ejecutado",
			["%s executed"] = "Se ejecutó %s",
			["%s failed · see Console"] = "%s falló · consulta la consola",
			["Search saved scripts"] = "Buscar scripts guardados",
			["No matching scripts"] = "No hay scripts que coincidan",
			["Saved in this session."] = "Guardado en esta sesión.",
			["Saved from the editor in this session."] = "Guardado desde el editor en esta sesión.",
			["Opened %s"] = "Se abrió %s",
			["Local search accepts up to 80 characters / 160 UTF-8 bytes."] = "La búsqueda local admite hasta 80 caracteres / 160 bytes UTF-8.",
			["Open a script in the editor first"] = "Primero abre un script en el editor",
			["Nothing to save"] = "No hay nada que guardar",
			["Updated %s"] = "Se actualizó %s",
			["Saved %s"] = "Se guardó %s",
			["RegisterScript expects { id, name, source, handler = function }."] = "RegisterScript espera { id, name, source, handler = function }.",
			["Registered %s"] = "Se registró %s",
			["Script source is not valid UTF-8."] = "El código del script no es UTF-8 válido.",
			["Script source exceeds the 6 MiB limit."] = "El código del script supera el límite de 6 MiB.",
			["This script has no source."] = "Este script no tiene código.",
			["API page count is invalid."] = "El número de páginas de la API no es válido.",
			["API response has an invalid %s schema."] = "La respuesta de la API tiene un esquema de %s no válido.",
			["API %s must be an array."] = "El campo %s de la API debe ser un arreglo.",
			["Verified"] = "Verificado",
			["Key"] = "Clave",
			["%s views"] = "%s vistas",
			["Search ScriptBlox"] = "Buscar en ScriptBlox",
			["Search RobloxScripts"] = "Buscar en RobloxScripts",
			["Free scripts from scriptblox.com"] = "Scripts gratuitos de scriptblox.com",
			["Scripts from robloxscripts.com"] = "Scripts de robloxscripts.com",
			["Latest"] = "Más recientes",
			["Top views"] = "Más vistos",
			["Top likes"] = "Con más likes",
			["No key"] = "Sin clave",
			["Unpatched"] = "Sin parchear",
			["Newest"] = "Más nuevos",
			["Trending"] = "Tendencias",
			["This game"] = "Este juego",
			["Script hub"] = "Hub de scripts",
			["Filters"] = "Filtros",
			["Sort"] = "Orden",
			["Only show"] = "Mostrar solo",
			["Apply"] = "Aplicar",
			["Reset"] = "Restablecer",
			["Search"] = "Buscar",
			["Request failed."] = "La solicitud falló.",
			["Request canceled. Tap Search to retry."] = "Solicitud cancelada. Toca Buscar para reintentar.",
			["game:HttpGet returned no text body."] = "game:HttpGet no devolvió un cuerpo de texto.",
			["HTTP response exceeds the 8 MiB limit."] = "La respuesta HTTP supera el límite de 8 MiB.",
			["Request canceled before the compatibility retry."] = "Solicitud cancelada antes del reintento de compatibilidad.",
			["game:HttpGet failed: %s"] = "game:HttpGet falló: %s",
			["HTTP request failed: %s"] = "La solicitud HTTP falló: %s",
			["HTTP adapter returned an invalid response."] = "El adaptador HTTP devolvió una respuesta no válida.",
			["Rate limited. Wait a moment and try again."] = "Límite de solicitudes alcanzado. Espera un momento e inténtalo de nuevo.",
			["HTTP request failed (%s)."] = "La solicitud HTTP falló (%s).",
			["unknown status"] = "estado desconocido",
			["HTTP response has no text body."] = "La respuesta HTTP no tiene cuerpo de texto.",
			["This host has no request or game:HttpGet function."] = "Este host no tiene la función request ni game:HttpGet.",
			["A request is still finishing. Please wait."] = "Aún hay una solicitud en curso. Espera, por favor.",
			["Loading…"] = "Cargando…",
			["Request timed out. Retry after the current request finishes."] = "La solicitud agotó el tiempo. Reintenta cuando termine la solicitud actual.",
			["Too large for the editor (%d bytes max). Run still works."] = "Demasiado grande para el editor (máx. %d bytes). Ejecutar sigue funcionando.",
			["Requested API page is invalid."] = "La página de la API solicitada no es válida.",
			["API response is not valid UTF-8."] = "La respuesta de la API no es UTF-8 válido.",
			["API response has an invalid result schema."] = "La respuesta de la API tiene un esquema de resultados no válido.",
			["API page count changed again. Tap Search to refresh."] = "El número de páginas de la API volvió a cambiar. Toca Buscar para actualizar.",
			["No scripts found. Try fewer filters."] = "No se encontraron scripts. Prueba con menos filtros.",
			["Search must be valid text up to 80 characters / 160 UTF-8 bytes."] = "La búsqueda debe ser texto válido de hasta 80 caracteres / 160 bytes UTF-8.",
			["Background blur"] = "Desenfoque de fondo",
			["Animations"] = "Animaciones",
			["Notifications"] = "Notificaciones",
			["Notifications on"] = "Notificaciones activadas",
			["Streamer mode"] = "Modo streamer",
			["Top bar button"] = "Botón en la barra superior",
			["Drag the Mitvia button anywhere"] = "Arrastra el botón de Mitvia a donde quieras",
			["Draggable window"] = "Ventana arrastrable",
			["Window position"] = "Posición de la ventana",
			["Center"] = "Centrar",
			["Editor font"] = "Fuente del editor",
			["UI Size"] = "Tamaño de interfaz",
			["FPS cap"] = "Límite de FPS",
			["Server"] = "Servidor",
			["Rejoin"] = "Reconectar",
			["Server hop"] = "Cambiar servidor",
			["Small server"] = "Servidor pequeño",
			["FPS cap is not supported by this executor"] = "Este ejecutor no admite el límite de FPS",
			["Rejoining…"] = "Reconectando…",
			["Looking for a server…"] = "Buscando un servidor…",
			["Joining server…"] = "Entrando al servidor…",
			["No other server found"] = "No se encontró otro servidor",
			["Server list unavailable"] = "Lista de servidores no disponible",
			["Teleport failed"] = "El teletransporte falló",
			["Home"] = "Inicio",
			["Welcome to Mitvia"] = "Bienvenido a Mitvia",
			["This tour shows where everything is. It has 7 stops."] = "Este recorrido te muestra dónde está todo. Tiene 7 paradas.",
			["Jump to any page, run a quick script in one tap and watch your FPS, ping and player count."] = "Ve a cualquier página, ejecuta un script rápido con un toque y consulta tus FPS, el ping y el número de jugadores.",
			["Write or paste a script here. Use + for another tab, tap a tab to rename it, then press Run."] = "Escribe o pega un script aquí. Usa + para abrir otra pestaña, toca una pestaña para renombrarla y luego pulsa Ejecutar.",
			["Your saved scripts are under Local. ScriptBlox and RobloxScripts search thousands more. Use Filters to narrow the results."] = "Tus scripts guardados están en Local. ScriptBlox y RobloxScripts buscan entre miles más. Usa Filtros para acotar los resultados.",
			["Everything the game and your scripts print shows up here, including errors."] = "Aquí aparece todo lo que imprimen el juego y tus scripts, incluidos los errores.",
			["Change the language and interface size here. Scroll down for Anti-AFK, the FPS cap and server tools."] = "Aquí puedes cambiar el idioma y el tamaño de la interfaz. Desplázate hacia abajo para ver Anti-AFK, el límite de FPS y las herramientas de servidor.",
			["Show and hide"] = "Mostrar y ocultar",
			["Tap the Mitvia button at any time to hide this window or bring it back. The tour ends here."] = "Toca el botón de Mitvia en cualquier momento para ocultar esta ventana o volver a mostrarla. El recorrido termina aquí.",
			["Skip"] = "Omitir",
			["Next"] = "Siguiente",
			["Done"] = "Listo",
			["Quick tour"] = "Recorrido rápido",
			["Start"] = "Iniciar",
			["Enter your key to continue"] = "Introduce tu clave para continuar",
			["Paste your key"] = "Pega tu clave",
			["Get key"] = "Obtener clave",
			["Verify"] = "Verificar",
			["Checking key…"] = "Comprobando la clave…",
			["Invalid key"] = "Clave no válida",
			["Key accepted"] = "Clave aceptada",
			["Key link copied"] = "Enlace de la clave copiado",
			["Enter a key first"] = "Primero introduce una clave",
			["Could not check the key"] = "No se pudo comprobar la clave",
			["Choose your language"] = "Elige tu idioma",
			["Language"] = "Idioma",
			["Hidden"] = "Oculto",
			["Loading icons"] = "Cargando iconos",
			["Preparing editor"] = "Preparando el editor",
			["Connecting console"] = "Conectando la consola",
			["Ready"] = "Listo",
		},
		pt = {
			["[Unprintable value]"] = "[Valor não imprimível]",
			["[%d bytes omitted from this label]"] = "[%d bytes omitidos neste rótulo]",
			["[hidden]"] = "[oculto]",
			["No scripts open"] = "Nenhum script aberto",
			["Create a tab to start editing."] = "Crie uma aba para começar a editar.",
			["New script"] = "Novo script",
			["Import rejected: native editor accepts at most %d UTF-8 bytes; current script preserved."] = "Importação rejeitada: o editor aceita no máximo %d bytes UTF-8; o script atual foi mantido.",
			["Import rejected: source is not valid UTF-8; current script preserved."] = "Importação rejeitada: o código não é UTF-8 válido; o script atual foi mantido.",
			["Renamed to %s"] = "Renomeado para %s",
			["New script · tap its tab to rename"] = "Novo script · toque na aba para renomear",
			["Save"] = "Salvar",
			["Paste"] = "Colar",
			["Clear"] = "Limpar",
			["Run"] = "Executar",
			["Edit"] = "Editar",
			["Reading clipboard…"] = "Lendo a área de transferência…",
			["Clipboard read timed out; current script preserved."] = "Tempo esgotado ao ler a área de transferência; o script atual foi mantido.",
			["Clipboard read failed; current script preserved."] = "Falha ao ler a área de transferência; o script atual foi mantido.",
			["Use your Android keyboard's Paste action in this editor."] = "Use a ação Colar do teclado do Android neste editor.",
			["Clipboard rejected: host must return text; current script preserved."] = "Área de transferência rejeitada: o host deve retornar texto; o script atual foi mantido.",
			["Clipboard rejected: text is not valid UTF-8; current script preserved."] = "Área de transferência rejeitada: o texto não é UTF-8 válido; o script atual foi mantido.",
			["Paste rejected: result exceeds %d UTF-8 bytes. Current script preserved."] = "Colagem rejeitada: o resultado excede %d bytes UTF-8. O script atual foi mantido.",
			["Paste rejected: selection splits a UTF-8 character. Current script preserved."] = "Colagem rejeitada: a seleção divide um caractere UTF-8. O script atual foi mantido.",
			["Inserted %d clipboard bytes"] = "%d bytes da área de transferência inseridos",
			["Editor cleared"] = "Editor limpo",
			["Welcome back"] = "Bem-vindo de volta",
			["Welcome back, %s"] = "Bem-vindo de volta, %s",
			["Settings"] = "Configurações",
			["Quick scripts"] = "Scripts rápidos",
			["Players"] = "Jogadores",
			["Player"] = "Jogador",
			["Game"] = "Jogo",
			["Roblox client"] = "Cliente Roblox",
			["%d messages"] = "Mensagens: %d",
			["Follow on"] = "Seguir: sim",
			["Follow off"] = "Seguir: não",
			["Waiting for Roblox output…"] = "Aguardando a saída do Roblox…",
			["[Console display limit: %d bytes not shown; full message retained.]"] = "[Limite de exibição do console: %d bytes não exibidos; a mensagem completa foi mantida.]",
			["History unavailable; new client output will still appear."] = "Histórico indisponível; novas saídas do cliente continuarão aparecendo.",
			["Hello world"] = "Olá, mundo",
			["Send your first message to the console."] = "Envie sua primeira mensagem para o console.",
			["Executor Tester"] = "Testador de executor",
			["Check the available runtime functions."] = "Verifique as funções de runtime disponíveis.",
			["Infinite yield"] = "Infinite Yield",
			["Open Infinite Yield."] = "Abra o Infinite Yield.",
			["Nothing to execute"] = "Nada para executar",
			["Execution rejected: source is oversized or not valid UTF-8."] = "Execução rejeitada: o código é grande demais ou não é UTF-8 válido.",
			["Script is already running"] = "O script já está em execução",
			["%s is already running"] = "%s já está em execução",
			["This script requires the host's loadstring and HTTP functions."] = "Este script requer as funções loadstring e HTTP do host.",
			["Host runtime unavailable · see Roblox Console"] = "Runtime do host indisponível · veja o console do Roblox",
			["%s needs a host runtime"] = "%s precisa de um runtime do host",
			["Execution failed · see Roblox Console"] = "Falha na execução · veja o console do Roblox",
			["%s failed to run"] = "Falha ao executar %s",
			["Running %s"] = "Executando %s",
			["Running"] = "Executando",
			["Executed %s"] = "%s executado",
			["Executed"] = "Executado",
			["%s executed"] = "%s executado",
			["%s failed · see Console"] = "%s falhou · veja o console",
			["Search saved scripts"] = "Buscar scripts salvos",
			["No matching scripts"] = "Nenhum script correspondente",
			["Saved in this session."] = "Salvo nesta sessão.",
			["Saved from the editor in this session."] = "Salvo do editor nesta sessão.",
			["Opened %s"] = "%s aberto",
			["Local search accepts up to 80 characters / 160 UTF-8 bytes."] = "A busca local aceita até 80 caracteres / 160 bytes UTF-8.",
			["Open a script in the editor first"] = "Abra um script no editor primeiro",
			["Nothing to save"] = "Nada para salvar",
			["Updated %s"] = "%s atualizado",
			["Saved %s"] = "%s salvo",
			["RegisterScript expects { id, name, source, handler = function }."] = "RegisterScript espera { id, name, source, handler = function }.",
			["Registered %s"] = "%s registrado",
			["Script source is not valid UTF-8."] = "O código do script não é UTF-8 válido.",
			["Script source exceeds the 6 MiB limit."] = "O código do script excede o limite de 6 MiB.",
			["This script has no source."] = "Este script não tem código-fonte.",
			["API page count is invalid."] = "A contagem de páginas da API é inválida.",
			["API response has an invalid %s schema."] = "A resposta da API tem um esquema de %s inválido.",
			["API %s must be an array."] = "O campo %s da API deve ser um array.",
			["Verified"] = "Verificado",
			["Key"] = "Chave",
			["%s views"] = "%s visualiz.",
			["Search ScriptBlox"] = "Buscar no ScriptBlox",
			["Search RobloxScripts"] = "Buscar no RobloxScripts",
			["Free scripts from scriptblox.com"] = "Scripts gratuitos de scriptblox.com",
			["Scripts from robloxscripts.com"] = "Scripts de robloxscripts.com",
			["Latest"] = "Mais recentes",
			["Top views"] = "Mais vistos",
			["Top likes"] = "Mais curtidos",
			["No key"] = "Sem chave",
			["Unpatched"] = "Sem patch",
			["Newest"] = "Mais novos",
			["Trending"] = "Em alta",
			["This game"] = "Este jogo",
			["Script hub"] = "Hub de scripts",
			["Filters"] = "Filtros",
			["Sort"] = "Ordem",
			["Only show"] = "Mostrar apenas",
			["Apply"] = "Aplicar",
			["Reset"] = "Redefinir",
			["Search"] = "Buscar",
			["Request failed."] = "A solicitação falhou.",
			["Request canceled. Tap Search to retry."] = "Solicitação cancelada. Toque em Buscar para tentar de novo.",
			["game:HttpGet returned no text body."] = "game:HttpGet não retornou um corpo de texto.",
			["HTTP response exceeds the 8 MiB limit."] = "A resposta HTTP excede o limite de 8 MiB.",
			["Request canceled before the compatibility retry."] = "Solicitação cancelada antes da nova tentativa de compatibilidade.",
			["game:HttpGet failed: %s"] = "game:HttpGet falhou: %s",
			["HTTP request failed: %s"] = "A solicitação HTTP falhou: %s",
			["HTTP adapter returned an invalid response."] = "O adaptador HTTP retornou uma resposta inválida.",
			["Rate limited. Wait a moment and try again."] = "Limite de solicitações atingido. Aguarde um momento e tente de novo.",
			["HTTP request failed (%s)."] = "A solicitação HTTP falhou (%s).",
			["unknown status"] = "status desconhecido",
			["HTTP response has no text body."] = "A resposta HTTP não tem corpo de texto.",
			["This host has no request or game:HttpGet function."] = "Este host não tem a função request nem game:HttpGet.",
			["A request is still finishing. Please wait."] = "Uma solicitação ainda está em andamento. Aguarde.",
			["Loading…"] = "Carregando…",
			["Request timed out. Retry after the current request finishes."] = "A solicitação expirou. Tente de novo quando a solicitação atual terminar.",
			["Too large for the editor (%d bytes max). Run still works."] = "Grande demais para o editor (máx. %d bytes). Executar ainda funciona.",
			["Requested API page is invalid."] = "A página da API solicitada é inválida.",
			["API response is not valid UTF-8."] = "A resposta da API não é UTF-8 válido.",
			["API response has an invalid result schema."] = "A resposta da API tem um esquema de resultados inválido.",
			["API page count changed again. Tap Search to refresh."] = "A contagem de páginas da API mudou de novo. Toque em Buscar para atualizar.",
			["No scripts found. Try fewer filters."] = "Nenhum script encontrado. Tente menos filtros.",
			["Search must be valid text up to 80 characters / 160 UTF-8 bytes."] = "A busca deve ser um texto válido de até 80 caracteres / 160 bytes UTF-8.",
			["Background blur"] = "Desfoque de fundo",
			["Animations"] = "Animações",
			["Notifications"] = "Notificações",
			["Notifications on"] = "Notificações ativadas",
			["Streamer mode"] = "Modo streamer",
			["Top bar button"] = "Botão na barra superior",
			["Drag the Mitvia button anywhere"] = "Arraste o botão do Mitvia para qualquer lugar",
			["Draggable window"] = "Janela arrastável",
			["Window position"] = "Posição da janela",
			["Center"] = "Centralizar",
			["Editor font"] = "Fonte do editor",
			["UI Size"] = "Tamanho da interface",
			["FPS cap"] = "Limite de FPS",
			["Server"] = "Servidor",
			["Rejoin"] = "Reentrar",
			["Server hop"] = "Trocar servidor",
			["Small server"] = "Servidor pequeno",
			["FPS cap is not supported by this executor"] = "Este executor não suporta limite de FPS",
			["Rejoining…"] = "Reentrando…",
			["Looking for a server…"] = "Procurando um servidor…",
			["Joining server…"] = "Entrando no servidor…",
			["No other server found"] = "Nenhum outro servidor encontrado",
			["Server list unavailable"] = "Lista de servidores indisponível",
			["Teleport failed"] = "O teletransporte falhou",
			["Home"] = "Início",
			["Welcome to Mitvia"] = "Bem-vindo ao Mitvia",
			["This tour shows where everything is. It has 7 stops."] = "Este tour mostra onde fica cada coisa. Ele tem 7 paradas.",
			["Jump to any page, run a quick script in one tap and watch your FPS, ping and player count."] = "Vá para qualquer página, execute um script rápido com um toque e acompanhe seu FPS, o ping e o número de jogadores.",
			["Write or paste a script here. Use + for another tab, tap a tab to rename it, then press Run."] = "Escreva ou cole um script aqui. Use + para abrir outra aba, toque em uma aba para renomeá-la e depois pressione Executar.",
			["Your saved scripts are under Local. ScriptBlox and RobloxScripts search thousands more. Use Filters to narrow the results."] = "Seus scripts salvos ficam em Local. ScriptBlox e RobloxScripts buscam milhares de outros. Use Filtros para refinar os resultados.",
			["Everything the game and your scripts print shows up here, including errors."] = "Tudo o que o jogo e seus scripts imprimem aparece aqui, incluindo erros.",
			["Change the language and interface size here. Scroll down for Anti-AFK, the FPS cap and server tools."] = "Mude o idioma e o tamanho da interface aqui. Role para baixo para ver o Anti-AFK, o limite de FPS e as ferramentas de servidor.",
			["Show and hide"] = "Mostrar e ocultar",
			["Tap the Mitvia button at any time to hide this window or bring it back. The tour ends here."] = "Toque no botão do Mitvia a qualquer momento para ocultar esta janela ou trazê-la de volta. O tour termina aqui.",
			["Skip"] = "Pular",
			["Next"] = "Próximo",
			["Done"] = "Concluir",
			["Quick tour"] = "Tour rápido",
			["Start"] = "Iniciar",
			["Enter your key to continue"] = "Digite sua chave para continuar",
			["Paste your key"] = "Cole sua chave",
			["Get key"] = "Obter chave",
			["Verify"] = "Verificar",
			["Checking key…"] = "Verificando a chave…",
			["Invalid key"] = "Chave inválida",
			["Key accepted"] = "Chave aceita",
			["Key link copied"] = "Link da chave copiado",
			["Enter a key first"] = "Digite uma chave primeiro",
			["Could not check the key"] = "Não foi possível verificar a chave",
			["Choose your language"] = "Escolha seu idioma",
			["Language"] = "Idioma",
			["Hidden"] = "Oculto",
			["Loading icons"] = "Carregando ícones",
			["Preparing editor"] = "Preparando o editor",
			["Connecting console"] = "Conectando o console",
			["Ready"] = "Pronto",
		},
		ru = {
			["[Unprintable value]"] = "[Непечатаемое значение]",
			["[%d bytes omitted from this label]"] = "[скрыто байт в этой надписи: %d]",
			["[hidden]"] = "[скрыто]",
			["Script %d"] = "Скрипт %d",
			["No scripts open"] = "Нет открытых скриптов",
			["Create a tab to start editing."] = "Создайте вкладку, чтобы начать редактирование.",
			["New script"] = "Новый скрипт",
			["Import rejected: native editor accepts at most %d UTF-8 bytes; current script preserved."] = "Импорт отклонён: редактор принимает не более %d байт UTF-8; текущий скрипт сохранён.",
			["Import rejected: source is not valid UTF-8; current script preserved."] = "Импорт отклонён: исходный код не является корректным UTF-8; текущий скрипт сохранён.",
			["Renamed to %s"] = "Переименовано в %s",
			["New script · tap its tab to rename"] = "Новый скрипт · нажмите на вкладку, чтобы переименовать",
			["Save"] = "Сохранить",
			["Paste"] = "Вставить",
			["Clear"] = "Очистить",
			["Run"] = "Запуск",
			["Edit"] = "Изменить",
			["Reading clipboard…"] = "Чтение буфера обмена…",
			["Clipboard read timed out; current script preserved."] = "Время чтения буфера обмена истекло; текущий скрипт сохранён.",
			["Clipboard read failed; current script preserved."] = "Не удалось прочитать буфер обмена; текущий скрипт сохранён.",
			["Use your Android keyboard's Paste action in this editor."] = "Используйте действие «Вставить» на клавиатуре Android в этом редакторе.",
			["Clipboard rejected: host must return text; current script preserved."] = "Буфер обмена отклонён: хост должен вернуть текст; текущий скрипт сохранён.",
			["Clipboard rejected: text is not valid UTF-8; current script preserved."] = "Буфер обмена отклонён: текст не является корректным UTF-8; текущий скрипт сохранён.",
			["Paste rejected: result exceeds %d UTF-8 bytes. Current script preserved."] = "Вставка отклонена: результат превышает %d байт UTF-8. Текущий скрипт сохранён.",
			["Paste rejected: selection splits a UTF-8 character. Current script preserved."] = "Вставка отклонена: выделение разрывает символ UTF-8. Текущий скрипт сохранён.",
			["Inserted %d clipboard bytes"] = "Вставлено байт из буфера обмена: %d",
			["Editor cleared"] = "Редактор очищен",
			["Welcome back"] = "С возвращением",
			["Welcome back, %s"] = "С возвращением, %s",
			["Editor"] = "Редактор",
			["Scripts"] = "Скрипты",
			["Console"] = "Консоль",
			["Settings"] = "Настройки",
			["Quick scripts"] = "Быстрые скрипты",
			["Players"] = "Игроки",
			["Player"] = "Игрок",
			["Executor"] = "Экзекутор",
			["Game"] = "Игра",
			["Roblox client"] = "Клиент Roblox",
			["%d messages"] = "Сообщений: %d",
			["Follow on"] = "Следить: вкл",
			["Follow off"] = "Следить: выкл",
			["Waiting for Roblox output…"] = "Ожидание вывода Roblox…",
			["[Console display limit: %d bytes not shown; full message retained.]"] = "[Лимит отображения консоли: не показано байт: %d; полное сообщение сохранено.]",
			["History unavailable; new client output will still appear."] = "История недоступна; новый вывод клиента будет отображаться.",
			["Hello world"] = "Привет, мир",
			["Send your first message to the console."] = "Отправьте первое сообщение в консоль.",
			["Executor Tester"] = "Тестер экзекутора",
			["Check the available runtime functions."] = "Проверьте доступные функции среды выполнения.",
			["Infinite yield"] = "Infinite Yield",
			["Open Infinite Yield."] = "Открыть Infinite Yield.",
			["Nothing to execute"] = "Нечего выполнять",
			["Execution rejected: source is oversized or not valid UTF-8."] = "Выполнение отклонено: исходный код слишком велик или не является корректным UTF-8.",
			["Script is already running"] = "Скрипт уже выполняется",
			["%s is already running"] = "%s уже выполняется",
			["This script requires the host's loadstring and HTTP functions."] = "Этому скрипту нужны функции loadstring и HTTP хоста.",
			["Host runtime unavailable · see Roblox Console"] = "Среда хоста недоступна · см. консоль Roblox",
			["%s needs a host runtime"] = "%s требует среду хоста",
			["Execution failed · see Roblox Console"] = "Ошибка выполнения · см. консоль Roblox",
			["%s failed to run"] = "Не удалось запустить: %s",
			["Running %s"] = "Выполняется: %s",
			["Running"] = "Выполняется",
			["Executed %s"] = "Выполнено: %s",
			["Executed"] = "Выполнено",
			["%s executed"] = "Выполнено: %s",
			["%s failed · see Console"] = "Ошибка: %s · см. консоль",
			["Search saved scripts"] = "Поиск сохранённых скриптов",
			["No matching scripts"] = "Подходящих скриптов нет",
			["Saved in this session."] = "Сохранено в этом сеансе.",
			["Saved from the editor in this session."] = "Сохранено из редактора в этом сеансе.",
			["Opened %s"] = "Открыто: %s",
			["Local search accepts up to 80 characters / 160 UTF-8 bytes."] = "Локальный поиск принимает до 80 символов / 160 байт UTF-8.",
			["Open a script in the editor first"] = "Сначала откройте скрипт в редакторе",
			["Nothing to save"] = "Нечего сохранять",
			["Updated %s"] = "Обновлено: %s",
			["Saved %s"] = "Сохранено: %s",
			["RegisterScript expects { id, name, source, handler = function }."] = "RegisterScript ожидает { id, name, source, handler = function }.",
			["Registered %s"] = "Зарегистрировано: %s",
			["Script source is not valid UTF-8."] = "Исходный код скрипта не является корректным UTF-8.",
			["Script source exceeds the 6 MiB limit."] = "Исходный код скрипта превышает лимит 6 МиБ.",
			["This script has no source."] = "У этого скрипта нет исходного кода.",
			["API page count is invalid."] = "Некорректное число страниц от API.",
			["API response has an invalid %s schema."] = "Ответ API имеет некорректную схему %s.",
			["API %s must be an array."] = "Поле %s в ответе API должно быть массивом.",
			["Verified"] = "Проверено",
			["Key"] = "Ключ",
			["%s views"] = "%s просм.",
			["Search ScriptBlox"] = "Поиск в ScriptBlox",
			["Search RobloxScripts"] = "Поиск в RobloxScripts",
			["Free scripts from scriptblox.com"] = "Бесплатные скрипты со scriptblox.com",
			["Scripts from robloxscripts.com"] = "Скрипты с robloxscripts.com",
			["Latest"] = "Новые",
			["Top views"] = "По просмотрам",
			["Top likes"] = "По лайкам",
			["No key"] = "Без ключа",
			["Universal"] = "Универсальные",
			["Unpatched"] = "Непропатченные",
			["Newest"] = "Новейшие",
			["Trending"] = "В тренде",
			["This game"] = "Эта игра",
			["Script hub"] = "Скрипт-хаб",
			["Filters"] = "Фильтры",
			["Sort"] = "Сортировка",
			["Only show"] = "Показывать только",
			["Apply"] = "Применить",
			["Reset"] = "Сбросить",
			["Local"] = "Свои",
			["Search"] = "Поиск",
			["Request failed."] = "Запрос не выполнен.",
			["Request canceled. Tap Search to retry."] = "Запрос отменён. Нажмите «Поиск», чтобы повторить.",
			["game:HttpGet returned no text body."] = "game:HttpGet не вернул текстовое тело.",
			["HTTP response exceeds the 8 MiB limit."] = "HTTP-ответ превышает лимит 8 МиБ.",
			["Request canceled before the compatibility retry."] = "Запрос отменён до повторной попытки в режиме совместимости.",
			["game:HttpGet failed: %s"] = "Ошибка game:HttpGet: %s",
			["HTTP request failed: %s"] = "Ошибка HTTP-запроса: %s",
			["HTTP adapter returned an invalid response."] = "HTTP-адаптер вернул некорректный ответ.",
			["Rate limited. Wait a moment and try again."] = "Слишком много запросов. Подождите немного и повторите попытку.",
			["HTTP request failed (%s)."] = "Ошибка HTTP-запроса (%s).",
			["unknown status"] = "неизвестный статус",
			["HTTP response has no text body."] = "HTTP-ответ не содержит текстового тела.",
			["This host has no request or game:HttpGet function."] = "У этого хоста нет функции request или game:HttpGet.",
			["A request is still finishing. Please wait."] = "Запрос ещё выполняется. Подождите.",
			["Loading…"] = "Загрузка…",
			["Request timed out. Retry after the current request finishes."] = "Время ожидания запроса истекло. Повторите после завершения текущего запроса.",
			["Too large for the editor (%d bytes max). Run still works."] = "Слишком большой для редактора (макс. %d байт). Запуск по-прежнему работает.",
			["Requested API page is invalid."] = "Запрошенная страница API некорректна.",
			["API response is not valid UTF-8."] = "Ответ API не является корректным UTF-8.",
			["API response has an invalid result schema."] = "Ответ API имеет некорректную схему результатов.",
			["API page count changed again. Tap Search to refresh."] = "Число страниц API снова изменилось. Нажмите «Поиск», чтобы обновить.",
			["No scripts found. Try fewer filters."] = "Скрипты не найдены. Попробуйте убрать часть фильтров.",
			["Search must be valid text up to 80 characters / 160 UTF-8 bytes."] = "Запрос должен быть корректным текстом до 80 символов / 160 байт UTF-8.",
			["Background blur"] = "Размытие фона",
			["Animations"] = "Анимации",
			["Notifications"] = "Уведомления",
			["Notifications on"] = "Уведомления включены",
			["Streamer mode"] = "Режим стримера",
			["Top bar button"] = "Кнопка в верхней панели",
			["Drag the Mitvia button anywhere"] = "Перетащите кнопку Mitvia в любое место",
			["Draggable window"] = "Перетаскиваемое окно",
			["Window position"] = "Положение окна",
			["Center"] = "По центру",
			["Editor font"] = "Шрифт редактора",
			["UI Size"] = "Размер интерфейса",
			["Anti-AFK"] = "Анти-АФК",
			["FPS cap"] = "Лимит FPS",
			["Server"] = "Сервер",
			["Rejoin"] = "Перезайти",
			["Server hop"] = "Сменить сервер",
			["Small server"] = "Малый сервер",
			["FPS cap is not supported by this executor"] = "Этот экзекутор не поддерживает лимит FPS",
			["Rejoining…"] = "Перезаход…",
			["Looking for a server…"] = "Поиск сервера…",
			["Joining server…"] = "Подключение к серверу…",
			["No other server found"] = "Другой сервер не найден",
			["Server list unavailable"] = "Список серверов недоступен",
			["Teleport failed"] = "Не удалось телепортироваться",
			["Home"] = "Главная",
			["Welcome to Mitvia"] = "Добро пожаловать в Mitvia",
			["This tour shows where everything is. It has 7 stops."] = "Этот тур покажет, где что находится. В нём 7 шагов.",
			["Jump to any page, run a quick script in one tap and watch your FPS, ping and player count."] = "Переходите на любую страницу, запускайте быстрый скрипт одним нажатием и следите за FPS, пингом и числом игроков.",
			["Write or paste a script here. Use + for another tab, tap a tab to rename it, then press Run."] = "Напишите или вставьте скрипт здесь. Нажмите +, чтобы открыть новую вкладку, нажмите на вкладку, чтобы переименовать её, затем нажмите «Запуск».",
			["Your saved scripts are under Local. ScriptBlox and RobloxScripts search thousands more. Use Filters to narrow the results."] = "Сохранённые скрипты находятся во вкладке «Свои». ScriptBlox и RobloxScripts ищут среди тысяч других. Сузьте результаты кнопкой «Фильтры».",
			["Everything the game and your scripts print shows up here, including errors."] = "Здесь отображается всё, что выводят игра и ваши скрипты, включая ошибки.",
			["Change the language and interface size here. Scroll down for Anti-AFK, the FPS cap and server tools."] = "Здесь меняются язык и размер интерфейса. Прокрутите вниз, чтобы найти Анти-АФК, лимит FPS и инструменты сервера.",
			["Show and hide"] = "Показать и скрыть",
			["Tap the Mitvia button at any time to hide this window or bring it back. The tour ends here."] = "Нажмите кнопку Mitvia в любой момент, чтобы скрыть это окно или вернуть его. На этом тур окончен.",
			["Skip"] = "Пропустить",
			["Next"] = "Далее",
			["Done"] = "Готово",
			["Quick tour"] = "Быстрый тур",
			["Start"] = "Начать",
			["Enter your key to continue"] = "Введите ключ, чтобы продолжить",
			["Paste your key"] = "Вставьте ключ",
			["Get key"] = "Получить ключ",
			["Verify"] = "Проверить",
			["Checking key…"] = "Проверка ключа…",
			["Invalid key"] = "Неверный ключ",
			["Key accepted"] = "Ключ принят",
			["Key link copied"] = "Ссылка на ключ скопирована",
			["Enter a key first"] = "Сначала введите ключ",
			["Could not check the key"] = "Не удалось проверить ключ",
			["Choose your language"] = "Выберите язык",
			["Language"] = "Язык",
			["Hidden"] = "Скрыто",
			["Loading icons"] = "Загрузка значков",
			["Preparing editor"] = "Подготовка редактора",
			["Connecting console"] = "Подключение консоли",
			["Ready"] = "Готово",
		},
		vi = {
			["[Unprintable value]"] = "[Giá trị không thể hiển thị]",
			["[%d bytes omitted from this label]"] = "[đã lược bỏ %d byte khỏi nhãn này]",
			["[hidden]"] = "[đã ẩn]",
			["Script %d"] = "Tập lệnh %d",
			["No scripts open"] = "Chưa mở tập lệnh nào",
			["Create a tab to start editing."] = "Tạo một thẻ để bắt đầu chỉnh sửa.",
			["New script"] = "Tập lệnh mới",
			["Import rejected: native editor accepts at most %d UTF-8 bytes; current script preserved."] = "Từ chối nhập: trình soạn thảo chỉ nhận tối đa %d byte UTF-8; tập lệnh hiện tại được giữ nguyên.",
			["Import rejected: source is not valid UTF-8; current script preserved."] = "Từ chối nhập: mã nguồn không phải UTF-8 hợp lệ; tập lệnh hiện tại được giữ nguyên.",
			["Renamed to %s"] = "Đã đổi tên thành %s",
			["New script · tap its tab to rename"] = "Tập lệnh mới · chạm vào thẻ để đổi tên",
			["Save"] = "Lưu",
			["Paste"] = "Dán",
			["Clear"] = "Xóa",
			["Run"] = "Chạy",
			["Edit"] = "Sửa",
			["Reading clipboard…"] = "Đang đọc bộ nhớ tạm…",
			["Clipboard read timed out; current script preserved."] = "Đọc bộ nhớ tạm quá thời gian; tập lệnh hiện tại được giữ nguyên.",
			["Clipboard read failed; current script preserved."] = "Không đọc được bộ nhớ tạm; tập lệnh hiện tại được giữ nguyên.",
			["Use your Android keyboard's Paste action in this editor."] = "Hãy dùng thao tác Dán trên bàn phím Android trong trình soạn thảo này.",
			["Clipboard rejected: host must return text; current script preserved."] = "Từ chối bộ nhớ tạm: host phải trả về văn bản; tập lệnh hiện tại được giữ nguyên.",
			["Clipboard rejected: text is not valid UTF-8; current script preserved."] = "Từ chối bộ nhớ tạm: văn bản không phải UTF-8 hợp lệ; tập lệnh hiện tại được giữ nguyên.",
			["Paste rejected: result exceeds %d UTF-8 bytes. Current script preserved."] = "Từ chối dán: kết quả vượt quá %d byte UTF-8. Tập lệnh hiện tại được giữ nguyên.",
			["Paste rejected: selection splits a UTF-8 character. Current script preserved."] = "Từ chối dán: vùng chọn cắt ngang một ký tự UTF-8. Tập lệnh hiện tại được giữ nguyên.",
			["Inserted %d clipboard bytes"] = "Đã chèn %d byte từ bộ nhớ tạm",
			["Editor cleared"] = "Đã xóa trình soạn thảo",
			["Welcome back"] = "Chào mừng trở lại",
			["Welcome back, %s"] = "Chào mừng trở lại, %s",
			["Editor"] = "Trình soạn thảo",
			["Scripts"] = "Tập lệnh",
			["Console"] = "Bảng điều khiển",
			["Settings"] = "Cài đặt",
			["Quick scripts"] = "Tập lệnh nhanh",
			["Players"] = "Người chơi",
			["Player"] = "Người chơi",
			["Game"] = "Trò chơi",
			["Roblox client"] = "Ứng dụng Roblox",
			["%d messages"] = "%d tin nhắn",
			["Follow on"] = "Theo dõi: bật",
			["Follow off"] = "Theo dõi: tắt",
			["Waiting for Roblox output…"] = "Đang chờ đầu ra từ Roblox…",
			["[Console display limit: %d bytes not shown; full message retained.]"] = "[Giới hạn hiển thị của bảng điều khiển: %d byte không được hiển thị; toàn bộ tin nhắn vẫn được giữ lại.]",
			["History unavailable; new client output will still appear."] = "Không có lịch sử; đầu ra mới của ứng dụng vẫn sẽ hiển thị.",
			["Hello world"] = "Xin chào thế giới",
			["Send your first message to the console."] = "Gửi tin nhắn đầu tiên của bạn tới bảng điều khiển.",
			["Executor Tester"] = "Kiểm tra executor",
			["Check the available runtime functions."] = "Kiểm tra các hàm runtime khả dụng.",
			["Infinite yield"] = "Infinite Yield",
			["Open Infinite Yield."] = "Mở Infinite Yield.",
			["Nothing to execute"] = "Không có gì để chạy",
			["Execution rejected: source is oversized or not valid UTF-8."] = "Từ chối chạy: mã nguồn quá lớn hoặc không phải UTF-8 hợp lệ.",
			["Script is already running"] = "Tập lệnh đang chạy rồi",
			["%s is already running"] = "%s đang chạy rồi",
			["This script requires the host's loadstring and HTTP functions."] = "Tập lệnh này cần các hàm loadstring và HTTP của host.",
			["Host runtime unavailable · see Roblox Console"] = "Runtime của host không khả dụng · xem bảng điều khiển Roblox",
			["%s needs a host runtime"] = "%s cần runtime của host",
			["Execution failed · see Roblox Console"] = "Chạy thất bại · xem bảng điều khiển Roblox",
			["%s failed to run"] = "Chạy %s thất bại",
			["Running %s"] = "Đang chạy %s",
			["Running"] = "Đang chạy",
			["Executed %s"] = "Đã chạy %s",
			["Executed"] = "Đã chạy",
			["%s executed"] = "Đã chạy %s",
			["%s failed · see Console"] = "%s thất bại · xem bảng điều khiển",
			["Search saved scripts"] = "Tìm tập lệnh đã lưu",
			["No matching scripts"] = "Không có tập lệnh phù hợp",
			["Saved in this session."] = "Đã lưu trong phiên này.",
			["Saved from the editor in this session."] = "Đã lưu từ trình soạn thảo trong phiên này.",
			["Opened %s"] = "Đã mở %s",
			["Local search accepts up to 80 characters / 160 UTF-8 bytes."] = "Tìm kiếm cục bộ nhận tối đa 80 ký tự / 160 byte UTF-8.",
			["Open a script in the editor first"] = "Hãy mở một tập lệnh trong trình soạn thảo trước",
			["Nothing to save"] = "Không có gì để lưu",
			["Updated %s"] = "Đã cập nhật %s",
			["Saved %s"] = "Đã lưu %s",
			["RegisterScript expects { id, name, source, handler = function }."] = "RegisterScript yêu cầu { id, name, source, handler = function }.",
			["Registered %s"] = "Đã đăng ký %s",
			["Script source is not valid UTF-8."] = "Mã nguồn tập lệnh không phải UTF-8 hợp lệ.",
			["Script source exceeds the 6 MiB limit."] = "Mã nguồn tập lệnh vượt quá giới hạn 6 MiB.",
			["This script has no source."] = "Tập lệnh này không có mã nguồn.",
			["API page count is invalid."] = "Số trang từ API không hợp lệ.",
			["API response has an invalid %s schema."] = "Phản hồi API có lược đồ %s không hợp lệ.",
			["API %s must be an array."] = "Trường %s của API phải là một mảng.",
			["Verified"] = "Đã xác minh",
			["Key"] = "Cần key",
			["%s views"] = "%s lượt xem",
			["Search ScriptBlox"] = "Tìm trên ScriptBlox",
			["Search RobloxScripts"] = "Tìm trên RobloxScripts",
			["Free scripts from scriptblox.com"] = "Tập lệnh miễn phí từ scriptblox.com",
			["Scripts from robloxscripts.com"] = "Tập lệnh từ robloxscripts.com",
			["Latest"] = "Mới nhất",
			["Top views"] = "Xem nhiều nhất",
			["Top likes"] = "Thích nhiều nhất",
			["No key"] = "Không cần key",
			["Universal"] = "Mọi trò chơi",
			["Unpatched"] = "Chưa bị vá",
			["Newest"] = "Mới nhất",
			["Trending"] = "Thịnh hành",
			["This game"] = "Trò chơi này",
			["Script hub"] = "Hub tập lệnh",
			["Filters"] = "Bộ lọc",
			["Sort"] = "Sắp xếp",
			["Only show"] = "Chỉ hiển thị",
			["Apply"] = "Áp dụng",
			["Reset"] = "Đặt lại",
			["Local"] = "Cục bộ",
			["Search"] = "Tìm",
			["Request failed."] = "Yêu cầu thất bại.",
			["Request canceled. Tap Search to retry."] = "Đã hủy yêu cầu. Chạm Tìm để thử lại.",
			["game:HttpGet returned no text body."] = "game:HttpGet không trả về nội dung văn bản.",
			["HTTP response exceeds the 8 MiB limit."] = "Phản hồi HTTP vượt quá giới hạn 8 MiB.",
			["Request canceled before the compatibility retry."] = "Yêu cầu bị hủy trước lần thử lại tương thích.",
			["game:HttpGet failed: %s"] = "game:HttpGet thất bại: %s",
			["HTTP request failed: %s"] = "Yêu cầu HTTP thất bại: %s",
			["HTTP adapter returned an invalid response."] = "Bộ điều hợp HTTP trả về phản hồi không hợp lệ.",
			["Rate limited. Wait a moment and try again."] = "Bị giới hạn tần suất. Hãy đợi một lát rồi thử lại.",
			["HTTP request failed (%s)."] = "Yêu cầu HTTP thất bại (%s).",
			["unknown status"] = "trạng thái không xác định",
			["HTTP response has no text body."] = "Phản hồi HTTP không có nội dung văn bản.",
			["This host has no request or game:HttpGet function."] = "Host này không có hàm request hoặc game:HttpGet.",
			["A request is still finishing. Please wait."] = "Một yêu cầu vẫn đang hoàn tất. Vui lòng đợi.",
			["Loading…"] = "Đang tải…",
			["Request timed out. Retry after the current request finishes."] = "Yêu cầu quá thời gian. Hãy thử lại sau khi yêu cầu hiện tại hoàn tất.",
			["Too large for the editor (%d bytes max). Run still works."] = "Quá lớn đối với trình soạn thảo (tối đa %d byte). Vẫn có thể chạy.",
			["Requested API page is invalid."] = "Trang API được yêu cầu không hợp lệ.",
			["API response is not valid UTF-8."] = "Phản hồi API không phải UTF-8 hợp lệ.",
			["API response has an invalid result schema."] = "Phản hồi API có lược đồ kết quả không hợp lệ.",
			["API page count changed again. Tap Search to refresh."] = "Số trang API lại thay đổi. Chạm Tìm để làm mới.",
			["No scripts found. Try fewer filters."] = "Không tìm thấy tập lệnh. Hãy thử ít bộ lọc hơn.",
			["Search must be valid text up to 80 characters / 160 UTF-8 bytes."] = "Nội dung tìm kiếm phải là văn bản hợp lệ, tối đa 80 ký tự / 160 byte UTF-8.",
			["Background blur"] = "Làm mờ nền",
			["Animations"] = "Hiệu ứng động",
			["Notifications"] = "Thông báo",
			["Notifications on"] = "Đã bật thông báo",
			["Streamer mode"] = "Chế độ streamer",
			["Top bar button"] = "Nút trên thanh trên cùng",
			["Drag the Mitvia button anywhere"] = "Kéo nút Mitvia đến bất kỳ đâu",
			["Draggable window"] = "Cửa sổ kéo được",
			["Window position"] = "Vị trí cửa sổ",
			["Center"] = "Căn giữa",
			["Editor font"] = "Cỡ chữ soạn thảo",
			["UI Size"] = "Cỡ giao diện",
			["Anti-AFK"] = "Chống AFK",
			["FPS cap"] = "Giới hạn FPS",
			["Server"] = "Máy chủ",
			["Rejoin"] = "Vào lại",
			["Server hop"] = "Đổi máy chủ",
			["Small server"] = "Máy chủ ít người",
			["FPS cap is not supported by this executor"] = "Executor này không hỗ trợ giới hạn FPS",
			["Rejoining…"] = "Đang vào lại…",
			["Looking for a server…"] = "Đang tìm máy chủ…",
			["Joining server…"] = "Đang vào máy chủ…",
			["No other server found"] = "Không tìm thấy máy chủ khác",
			["Server list unavailable"] = "Không lấy được danh sách máy chủ",
			["Teleport failed"] = "Dịch chuyển thất bại",
			["Home"] = "Trang chủ",
			["Welcome to Mitvia"] = "Chào mừng đến với Mitvia",
			["This tour shows where everything is. It has 7 stops."] = "Hướng dẫn này cho bạn biết mọi thứ nằm ở đâu. Có 7 bước.",
			["Jump to any page, run a quick script in one tap and watch your FPS, ping and player count."] = "Chuyển đến bất kỳ trang nào, chạy tập lệnh nhanh chỉ với một chạm và theo dõi FPS, ping cùng số người chơi.",
			["Write or paste a script here. Use + for another tab, tap a tab to rename it, then press Run."] = "Viết hoặc dán tập lệnh vào đây. Dùng + để mở thêm thẻ, chạm vào thẻ để đổi tên, rồi nhấn Chạy.",
			["Your saved scripts are under Local. ScriptBlox and RobloxScripts search thousands more. Use Filters to narrow the results."] = "Tập lệnh đã lưu nằm trong mục Cục bộ. ScriptBlox và RobloxScripts tìm trong hàng nghìn tập lệnh khác. Dùng Bộ lọc để thu hẹp kết quả.",
			["Everything the game and your scripts print shows up here, including errors."] = "Mọi thứ trò chơi và tập lệnh của bạn in ra đều hiện ở đây, kể cả lỗi.",
			["Change the language and interface size here. Scroll down for Anti-AFK, the FPS cap and server tools."] = "Đổi ngôn ngữ và cỡ giao diện tại đây. Cuộn xuống để thấy Chống AFK, giới hạn FPS và các công cụ máy chủ.",
			["Show and hide"] = "Hiện và ẩn",
			["Tap the Mitvia button at any time to hide this window or bring it back. The tour ends here."] = "Chạm vào nút Mitvia bất cứ lúc nào để ẩn hoặc hiện lại cửa sổ này. Hướng dẫn kết thúc tại đây.",
			["Skip"] = "Bỏ qua",
			["Next"] = "Tiếp",
			["Done"] = "Xong",
			["Quick tour"] = "Hướng dẫn nhanh",
			["Start"] = "Bắt đầu",
			["Enter your key to continue"] = "Nhập key của bạn để tiếp tục",
			["Paste your key"] = "Dán key của bạn",
			["Get key"] = "Lấy key",
			["Verify"] = "Xác minh",
			["Checking key…"] = "Đang kiểm tra key…",
			["Invalid key"] = "Key không hợp lệ",
			["Key accepted"] = "Key hợp lệ",
			["Key link copied"] = "Đã sao chép liên kết lấy key",
			["Enter a key first"] = "Hãy nhập key trước",
			["Could not check the key"] = "Không kiểm tra được key",
			["Choose your language"] = "Chọn ngôn ngữ",
			["Language"] = "Ngôn ngữ",
			["Hidden"] = "Đã ẩn",
			["Loading icons"] = "Đang tải biểu tượng",
			["Preparing editor"] = "Đang chuẩn bị trình soạn thảo",
			["Connecting console"] = "Đang kết nối bảng điều khiển",
			["Ready"] = "Sẵn sàng",
		},
	},
}
T = function(key, ...)
	local pack = i18n.strings[i18n.language]
	local text = pack and pack[key] or key
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string.format, text, ...)
		return ok and formatted or text
	end
	return text
end
i18n.apply = function(entry)
	local object, text = entry.object, T(entry.key)
	object[entry.prop] = text
	if not entry.width or entry.prop ~= "Text" then return end
	local function fits(size, width)
		return TextService:GetTextSize(text, size, object.Font, Vector2.new(4000, 100)).X <= width
	end
	local size, width = entry.size, entry.width
	if entry.icon then entry.icon.Visible = true end
	while size > math.max(8, entry.size - 2) and not fits(size, width) do size -= 1 end
	if not fits(size, width) then
		if entry.icon then
			entry.icon.Visible = false
			width += 18
			size = entry.size
		end
		while size > 7 and not fits(size, width) do size -= 1 end
	end
	object.TextSize = size
end
localize = function(object, key, width, prop, iconHolder)
	for _, entry in ipairs(i18n.bound) do
		if entry.object == object then
			entry.key = key
			i18n.apply(entry)
			return object
		end
	end
	local entry = { object = object, key = key, width = width, prop = prop or "Text", icon = iconHolder, size = prop == nil and object.TextSize or nil }
	table.insert(i18n.bound, entry)
	i18n.apply(entry)
	return object
end
i18n.set = function(code)
	i18n.language = i18n.names[code] and code or "en"
	for _, entry in ipairs(i18n.bound) do
		if entry.object.Parent then i18n.apply(entry) end
	end
	if i18n.refresh then i18n.refresh() end
end
for code, extra in pairs({
	pl = {
		["Save console"] = "Zapisz konsolę",
		["These logs will be saved in the Workspace folder as: Mitvia -> Console"] = "Te logi zostaną zapisane w folderze Workspace jako: Mitvia -> Console",
		["Proceed"] = "Kontynuuj",
		["Close"] = "Zamknij",
		["Save all"] = "Zapisz wszystko",
		["Console saved · %s"] = "Zapisano konsolę · %s",
		["Saving files is unavailable on this executor"] = "Zapisywanie plików jest niedostępne w tym executorze",
		["Nothing to save yet"] = "Nie ma czego zapisać",
		["Restore"] = "Przywróć",
		["Saved script"] = "Zapisany skrypt",
		["Saved"] = "Zapisane",
		["Favorites"] = "Ulubione",
		["Recent"] = "Ostatnie",
		["Deleted %s"] = "Usunięto %s",
		["Added to favorites"] = "Dodano do ulubionych",
		["Removed from favorites"] = "Usunięto z ulubionych",
		["Run it once before adding it to favorites"] = "Uruchom raz, zanim dodasz do ulubionych",
		["Too large to save"] = "Za duży, by zapisać",
		["Nothing to undo"] = "Nie ma czego cofnąć",
		["Nothing to redo"] = "Nie ma czego ponowić",
		["Undone"] = "Cofnięto",
		["Redone"] = "Ponowiono",
		["Script copied"] = "Skopiowano skrypt",
		["Clipboard is unavailable on this executor"] = "Schowek jest niedostępny w tym executorze",
		["Nothing to copy"] = "Nie ma czego kopiować",
		["All"] = "Wszystko",
		["Errors"] = "Błędy",
		["Warnings"] = "Ostrzeżenia",
		["Output"] = "Wyjście",
		["Copy all"] = "Kopiuj wszystko",
		["Line copied"] = "Skopiowano wiersz",
		["Console copied"] = "Skopiowano konsolę",
	},
	de = {
		["Save console"] = "Konsole speichern",
		["These logs will be saved in the Workspace folder as: Mitvia -> Console"] = "Diese Logs werden im Workspace-Ordner gespeichert unter: Mitvia -> Console",
		["Proceed"] = "Fortfahren",
		["Close"] = "Schließen",
		["Save all"] = "Alles speichern",
		["Console saved · %s"] = "Konsole gespeichert · %s",
		["Saving files is unavailable on this executor"] = "Dateien speichern ist in diesem Executor nicht verfügbar",
		["Nothing to save yet"] = "Nichts zu speichern",
		["Restore"] = "Wiederherstellen",
		["Saved script"] = "Gespeichertes Skript",
		["Saved"] = "Gespeichert",
		["Favorites"] = "Favoriten",
		["Recent"] = "Zuletzt",
		["Deleted %s"] = "%s gelöscht",
		["Added to favorites"] = "Zu Favoriten hinzugefügt",
		["Removed from favorites"] = "Aus Favoriten entfernt",
		["Run it once before adding it to favorites"] = "Einmal ausführen, bevor du es zu den Favoriten hinzufügst",
		["Too large to save"] = "Zu groß zum Speichern",
		["Nothing to undo"] = "Nichts rückgängig zu machen",
		["Nothing to redo"] = "Nichts zu wiederholen",
		["Undone"] = "Rückgängig gemacht",
		["Redone"] = "Wiederholt",
		["Script copied"] = "Skript kopiert",
		["Clipboard is unavailable on this executor"] = "Zwischenablage ist in diesem Executor nicht verfügbar",
		["Nothing to copy"] = "Nichts zu kopieren",
		["All"] = "Alle",
		["Errors"] = "Fehler",
		["Warnings"] = "Warnungen",
		["Output"] = "Ausgabe",
		["Copy all"] = "Alles kopieren",
		["Line copied"] = "Zeile kopiert",
		["Console copied"] = "Konsole kopiert",
	},
	es = {
		["Save console"] = "Guardar consola",
		["These logs will be saved in the Workspace folder as: Mitvia -> Console"] = "Estos registros se guardarán en la carpeta Workspace como: Mitvia -> Console",
		["Proceed"] = "Continuar",
		["Close"] = "Cerrar",
		["Save all"] = "Guardar todo",
		["Console saved · %s"] = "Consola guardada · %s",
		["Saving files is unavailable on this executor"] = "Guardar archivos no está disponible en este executor",
		["Nothing to save yet"] = "Nada que guardar",
		["Restore"] = "Restaurar",
		["Saved script"] = "Script guardado",
		["Saved"] = "Guardados",
		["Favorites"] = "Favoritos",
		["Recent"] = "Recientes",
		["Deleted %s"] = "%s eliminado",
		["Added to favorites"] = "Añadido a favoritos",
		["Removed from favorites"] = "Quitado de favoritos",
		["Run it once before adding it to favorites"] = "Ejecútalo una vez antes de añadirlo a favoritos",
		["Too large to save"] = "Demasiado grande para guardar",
		["Nothing to undo"] = "Nada que deshacer",
		["Nothing to redo"] = "Nada que rehacer",
		["Undone"] = "Deshecho",
		["Redone"] = "Rehecho",
		["Script copied"] = "Script copiado",
		["Clipboard is unavailable on this executor"] = "El portapapeles no está disponible en este executor",
		["Nothing to copy"] = "Nada que copiar",
		["All"] = "Todo",
		["Errors"] = "Errores",
		["Warnings"] = "Avisos",
		["Output"] = "Salida",
		["Copy all"] = "Copiar todo",
		["Line copied"] = "Línea copiada",
		["Console copied"] = "Consola copiada",
	},
	pt = {
		["Save console"] = "Salvar console",
		["These logs will be saved in the Workspace folder as: Mitvia -> Console"] = "Estes logs serão salvos na pasta Workspace como: Mitvia -> Console",
		["Proceed"] = "Continuar",
		["Close"] = "Fechar",
		["Save all"] = "Salvar tudo",
		["Console saved · %s"] = "Console salvo · %s",
		["Saving files is unavailable on this executor"] = "Salvar arquivos não está disponível neste executor",
		["Nothing to save yet"] = "Nada para salvar",
		["Restore"] = "Restaurar",
		["Saved script"] = "Script salvo",
		["Saved"] = "Salvos",
		["Favorites"] = "Favoritos",
		["Recent"] = "Recentes",
		["Deleted %s"] = "%s excluído",
		["Added to favorites"] = "Adicionado aos favoritos",
		["Removed from favorites"] = "Removido dos favoritos",
		["Run it once before adding it to favorites"] = "Execute uma vez antes de adicionar aos favoritos",
		["Too large to save"] = "Grande demais para salvar",
		["Nothing to undo"] = "Nada para desfazer",
		["Nothing to redo"] = "Nada para refazer",
		["Undone"] = "Desfeito",
		["Redone"] = "Refeito",
		["Script copied"] = "Script copiado",
		["Clipboard is unavailable on this executor"] = "A área de transferência não está disponível neste executor",
		["Nothing to copy"] = "Nada para copiar",
		["All"] = "Tudo",
		["Errors"] = "Erros",
		["Warnings"] = "Avisos",
		["Output"] = "Saída",
		["Copy all"] = "Copiar tudo",
		["Line copied"] = "Linha copiada",
		["Console copied"] = "Console copiado",
	},
	ru = {
		["Save console"] = "Сохранить консоль",
		["These logs will be saved in the Workspace folder as: Mitvia -> Console"] = "Эти логи будут сохранены в папке Workspace как: Mitvia -> Console",
		["Proceed"] = "Продолжить",
		["Close"] = "Закрыть",
		["Save all"] = "Сохранить всё",
		["Console saved · %s"] = "Консоль сохранена · %s",
		["Saving files is unavailable on this executor"] = "Сохранение файлов недоступно в этом экзекуторе",
		["Nothing to save yet"] = "Нечего сохранять",
		["Restore"] = "Восстановить",
		["Saved script"] = "Сохранённый скрипт",
		["Saved"] = "Сохранённые",
		["Favorites"] = "Избранное",
		["Recent"] = "Недавние",
		["Deleted %s"] = "%s удалён",
		["Added to favorites"] = "Добавлено в избранное",
		["Removed from favorites"] = "Удалено из избранного",
		["Run it once before adding it to favorites"] = "Запустите один раз, прежде чем добавить в избранное",
		["Too large to save"] = "Слишком большой для сохранения",
		["Nothing to undo"] = "Нечего отменять",
		["Nothing to redo"] = "Нечего повторять",
		["Undone"] = "Отменено",
		["Redone"] = "Повторено",
		["Script copied"] = "Скрипт скопирован",
		["Clipboard is unavailable on this executor"] = "Буфер обмена недоступен в этом экзекуторе",
		["Nothing to copy"] = "Нечего копировать",
		["All"] = "Все",
		["Errors"] = "Ошибки",
		["Warnings"] = "Предупреждения",
		["Output"] = "Вывод",
		["Copy all"] = "Копировать всё",
		["Line copied"] = "Строка скопирована",
		["Console copied"] = "Консоль скопирована",
	},
	vi = {
		["Save console"] = "Lưu console",
		["These logs will be saved in the Workspace folder as: Mitvia -> Console"] = "Các log này sẽ được lưu trong thư mục Workspace tại: Mitvia -> Console",
		["Proceed"] = "Tiếp tục",
		["Close"] = "Đóng",
		["Save all"] = "Lưu tất cả",
		["Console saved · %s"] = "Đã lưu console · %s",
		["Saving files is unavailable on this executor"] = "Executor này không hỗ trợ lưu tệp",
		["Nothing to save yet"] = "Không có gì để lưu",
		["Restore"] = "Khôi phục",
		["Saved script"] = "Script đã lưu",
		["Saved"] = "Đã lưu",
		["Favorites"] = "Yêu thích",
		["Recent"] = "Gần đây",
		["Deleted %s"] = "Đã xóa %s",
		["Added to favorites"] = "Đã thêm vào yêu thích",
		["Removed from favorites"] = "Đã xóa khỏi yêu thích",
		["Run it once before adding it to favorites"] = "Hãy chạy một lần trước khi thêm vào yêu thích",
		["Too large to save"] = "Quá lớn để lưu",
		["Nothing to undo"] = "Không có gì để hoàn tác",
		["Nothing to redo"] = "Không có gì để làm lại",
		["Undone"] = "Đã hoàn tác",
		["Redone"] = "Đã làm lại",
		["Script copied"] = "Đã sao chép script",
		["Clipboard is unavailable on this executor"] = "Executor này không hỗ trợ clipboard",
		["Nothing to copy"] = "Không có gì để sao chép",
		["All"] = "Tất cả",
		["Errors"] = "Lỗi",
		["Warnings"] = "Cảnh báo",
		["Output"] = "Đầu ra",
		["Copy all"] = "Sao chép tất cả",
		["Line copied"] = "Đã sao chép dòng",
		["Console copied"] = "Đã sao chép console",
	},
}) do
	if i18n.strings[code] then
		for key, text in pairs(extra) do i18n.strings[code][key] = text end
	end
end
for code, extra in pairs({
	pl = {
		["A short walk through the window. Tap Next to continue or Skip to leave."] = "Krótki spacer po oknie. Dotknij Dalej, aby kontynuować, lub Pomiń, aby wyjść.",
		["Navigation"] = "Nawigacja",
		["These icons switch between Home, Editor, Scripts, Console and Settings."] = "Te ikony przełączają między stronami: Start, Edytor, Skrypty, Konsola i Ustawienia.",
		["Undo, redo and copy"] = "Cofnij, ponów i kopiuj",
		["Step back or forward through your edits, or copy the whole script."] = "Cofaj lub ponawiaj zmiany albo skopiuj cały skrypt.",
		["Save and run"] = "Zapisz i uruchom",
		["Save keeps the script in your Local list. Run executes it and shows the result as a notification."] = "Zapisz zachowuje skrypt na liście Lokalne. Uruchom wykonuje go i pokazuje wynik w powiadomieniu.",
		["Favorites and recent"] = "Ulubione i ostatnie",
		["Star a script online to keep it under Favorites. Scripts you run from the hub appear under Recent."] = "Oznacz skrypt gwiazdką, aby trafił do Ulubionych. Skrypty uruchomione z huba pojawiają się w Ostatnich.",
		["Filter and save"] = "Filtruj i zapisuj",
		["Filter by type, tap a line to copy it, or use Save all to write the log to a file."] = "Filtruj według typu, dotknij wiersza, aby go skopiować, lub użyj Zapisz wszystko, aby zapisać log do pliku.",
		["Back"] = "Wstecz",
	},
	de = {
		["A short walk through the window. Tap Next to continue or Skip to leave."] = "Ein kurzer Rundgang durch das Fenster. Tippe auf Weiter, um fortzufahren, oder auf Überspringen, um zu beenden.",
		["Navigation"] = "Navigation",
		["These icons switch between Home, Editor, Scripts, Console and Settings."] = "Diese Symbole wechseln zwischen Start, Editor, Skripten, Konsole und Einstellungen.",
		["Undo, redo and copy"] = "Rückgängig, wiederholen und kopieren",
		["Step back or forward through your edits, or copy the whole script."] = "Gehe in deinen Änderungen vor oder zurück oder kopiere das ganze Skript.",
		["Save and run"] = "Speichern und ausführen",
		["Save keeps the script in your Local list. Run executes it and shows the result as a notification."] = "Speichern legt das Skript in deiner Liste Lokal ab. Ausführen startet es und zeigt das Ergebnis als Benachrichtigung.",
		["Favorites and recent"] = "Favoriten und zuletzt",
		["Star a script online to keep it under Favorites. Scripts you run from the hub appear under Recent."] = "Markiere ein Skript mit dem Stern, um es unter Favoriten zu behalten. Aus dem Hub gestartete Skripte erscheinen unter Zuletzt.",
		["Filter and save"] = "Filtern und speichern",
		["Filter by type, tap a line to copy it, or use Save all to write the log to a file."] = "Filtere nach Typ, tippe auf eine Zeile, um sie zu kopieren, oder schreibe das Log mit Alles speichern in eine Datei.",
		["Back"] = "Zurück",
	},
	es = {
		["A short walk through the window. Tap Next to continue or Skip to leave."] = "Un breve recorrido por la ventana. Toca Siguiente para continuar u Omitir para salir.",
		["Navigation"] = "Navegación",
		["These icons switch between Home, Editor, Scripts, Console and Settings."] = "Estos iconos cambian entre Inicio, Editor, Scripts, Consola y Ajustes.",
		["Undo, redo and copy"] = "Deshacer, rehacer y copiar",
		["Step back or forward through your edits, or copy the whole script."] = "Avanza o retrocede por tus cambios, o copia el script completo.",
		["Save and run"] = "Guardar y ejecutar",
		["Save keeps the script in your Local list. Run executes it and shows the result as a notification."] = "Guardar conserva el script en tu lista Local. Ejecutar lo lanza y muestra el resultado como notificación.",
		["Favorites and recent"] = "Favoritos y recientes",
		["Star a script online to keep it under Favorites. Scripts you run from the hub appear under Recent."] = "Marca un script con la estrella para tenerlo en Favoritos. Los scripts que ejecutas desde el hub aparecen en Recientes.",
		["Filter and save"] = "Filtrar y guardar",
		["Filter by type, tap a line to copy it, or use Save all to write the log to a file."] = "Filtra por tipo, toca una línea para copiarla o usa Guardar todo para escribir el registro en un archivo.",
		["Back"] = "Atrás",
	},
	pt = {
		["A short walk through the window. Tap Next to continue or Skip to leave."] = "Um passeio rápido pela janela. Toque em Próximo para continuar ou em Pular para sair.",
		["Navigation"] = "Navegação",
		["These icons switch between Home, Editor, Scripts, Console and Settings."] = "Estes ícones alternam entre Início, Editor, Scripts, Console e Configurações.",
		["Undo, redo and copy"] = "Desfazer, refazer e copiar",
		["Step back or forward through your edits, or copy the whole script."] = "Avance ou volte pelas suas edições, ou copie o script inteiro.",
		["Save and run"] = "Salvar e executar",
		["Save keeps the script in your Local list. Run executes it and shows the result as a notification."] = "Salvar guarda o script na sua lista Local. Executar roda o script e mostra o resultado como notificação.",
		["Favorites and recent"] = "Favoritos e recentes",
		["Star a script online to keep it under Favorites. Scripts you run from the hub appear under Recent."] = "Marque um script com a estrela para mantê-lo em Favoritos. Os scripts executados pelo hub aparecem em Recentes.",
		["Filter and save"] = "Filtrar e salvar",
		["Filter by type, tap a line to copy it, or use Save all to write the log to a file."] = "Filtre por tipo, toque em uma linha para copiá-la ou use Salvar tudo para gravar o log em um arquivo.",
		["Back"] = "Voltar",
	},
	ru = {
		["A short walk through the window. Tap Next to continue or Skip to leave."] = "Короткая прогулка по окну. Нажмите Далее, чтобы продолжить, или Пропустить, чтобы выйти.",
		["Navigation"] = "Навигация",
		["These icons switch between Home, Editor, Scripts, Console and Settings."] = "Эти значки переключают страницы: Главная, Редактор, Скрипты, Консоль и Настройки.",
		["Undo, redo and copy"] = "Отмена, повтор и копирование",
		["Step back or forward through your edits, or copy the whole script."] = "Шагайте назад и вперёд по правкам или скопируйте весь скрипт.",
		["Save and run"] = "Сохранить и запустить",
		["Save keeps the script in your Local list. Run executes it and shows the result as a notification."] = "Сохранить оставляет скрипт в списке Локальные. Запуск выполняет его и показывает результат в уведомлении.",
		["Favorites and recent"] = "Избранное и недавние",
		["Star a script online to keep it under Favorites. Scripts you run from the hub appear under Recent."] = "Отметьте скрипт звёздочкой, чтобы он попал в Избранное. Скрипты, запущенные из хаба, появляются в Недавних.",
		["Filter and save"] = "Фильтр и сохранение",
		["Filter by type, tap a line to copy it, or use Save all to write the log to a file."] = "Фильтруйте по типу, нажмите на строку, чтобы скопировать её, или сохраните лог в файл кнопкой Сохранить всё.",
		["Back"] = "Назад",
	},
	vi = {
		["A short walk through the window. Tap Next to continue or Skip to leave."] = "Một vòng dạo nhanh quanh cửa sổ. Chạm Tiếp để tiếp tục hoặc Bỏ qua để thoát.",
		["Navigation"] = "Điều hướng",
		["These icons switch between Home, Editor, Scripts, Console and Settings."] = "Các biểu tượng này chuyển giữa Trang chủ, Trình soạn thảo, Script, Console và Cài đặt.",
		["Undo, redo and copy"] = "Hoàn tác, làm lại và sao chép",
		["Step back or forward through your edits, or copy the whole script."] = "Lùi hoặc tiến qua các chỉnh sửa, hoặc sao chép toàn bộ script.",
		["Save and run"] = "Lưu và chạy",
		["Save keeps the script in your Local list. Run executes it and shows the result as a notification."] = "Lưu giữ script trong danh sách Cục bộ. Chạy sẽ thực thi script và báo kết quả bằng thông báo.",
		["Favorites and recent"] = "Yêu thích và gần đây",
		["Star a script online to keep it under Favorites. Scripts you run from the hub appear under Recent."] = "Gắn sao một script để giữ trong Yêu thích. Script bạn chạy từ hub sẽ xuất hiện trong Gần đây.",
		["Filter and save"] = "Lọc và lưu",
		["Filter by type, tap a line to copy it, or use Save all to write the log to a file."] = "Lọc theo loại, chạm vào một dòng để sao chép, hoặc dùng Lưu tất cả để ghi log ra tệp.",
		["Back"] = "Quay lại",
	},
	fr = {
		["Editor"] = "Éditeur",
		["A short walk through the window. Tap Next to continue or Skip to leave."] = "Une courte visite de la fenêtre. Touchez Suivant pour continuer ou Passer pour quitter.",
		["Navigation"] = "Navigation",
		["These icons switch between Home, Editor, Scripts, Console and Settings."] = "Ces icônes permettent de passer entre Accueil, Éditeur, Scripts, Console et Paramètres.",
		["Undo, redo and copy"] = "Annuler, rétablir et copier",
		["Step back or forward through your edits, or copy the whole script."] = "Revenez en arrière ou avancez dans vos modifications, ou copiez tout le script.",
		["Save and run"] = "Enregistrer et exécuter",
		["Save keeps the script in your Local list. Run executes it and shows the result as a notification."] = "Enregistrer garde le script dans votre liste Local. Exécuter le lance et affiche le résultat en notification.",
		["Favorites and recent"] = "Favoris et récents",
		["Star a script online to keep it under Favorites. Scripts you run from the hub appear under Recent."] = "Ajoutez une étoile à un script pour le garder dans Favoris. Les scripts lancés depuis le hub apparaissent dans Récents.",
		["Filter and save"] = "Filtrer et enregistrer",
		["Filter by type, tap a line to copy it, or use Save all to write the log to a file."] = "Filtrez par type, touchez une ligne pour la copier, ou utilisez Tout enregistrer pour écrire le journal dans un fichier.",
		["Back"] = "Retour",
	},
}) do
	if i18n.strings[code] then
		for key, text in pairs(extra) do i18n.strings[code][key] = text end
	end
end
for code, extra in pairs({
	pl = {
		["Account"] = "Konto",
		["Key status"] = "Stan klucza",
		["Expires"] = "Wygasa",
		["Time left"] = "Pozostało",
		["Active"] = "Aktywny",
		["Expired"] = "Wygasł",
		["Never"] = "Nigdy",
		["No key"] = "Brak klucza",
		["No key required"] = "Klucz nie jest wymagany",
		["%d days"] = "%d dni",
		["%d hours"] = "%d godz.",
		["Less than an hour"] = "Mniej niż godzina",
	},
	de = {
		["Account"] = "Konto",
		["Key status"] = "Schlüsselstatus",
		["Expires"] = "Läuft ab",
		["Time left"] = "Verbleibend",
		["Active"] = "Aktiv",
		["Expired"] = "Abgelaufen",
		["Never"] = "Nie",
		["No key"] = "Kein Schlüssel",
		["No key required"] = "Kein Schlüssel nötig",
		["%d days"] = "%d Tage",
		["%d hours"] = "%d Std.",
		["Less than an hour"] = "Weniger als eine Stunde",
	},
	es = {
		["Account"] = "Cuenta",
		["Key status"] = "Estado de la clave",
		["Expires"] = "Caduca",
		["Time left"] = "Tiempo restante",
		["Active"] = "Activa",
		["Expired"] = "Caducada",
		["Never"] = "Nunca",
		["No key"] = "Sin clave",
		["No key required"] = "No se requiere clave",
		["%d days"] = "%d días",
		["%d hours"] = "%d horas",
		["Less than an hour"] = "Menos de una hora",
	},
	pt = {
		["Account"] = "Conta",
		["Key status"] = "Status da chave",
		["Expires"] = "Expira",
		["Time left"] = "Tempo restante",
		["Active"] = "Ativa",
		["Expired"] = "Expirada",
		["Never"] = "Nunca",
		["No key"] = "Sem chave",
		["No key required"] = "Chave não necessária",
		["%d days"] = "%d dias",
		["%d hours"] = "%d horas",
		["Less than an hour"] = "Menos de uma hora",
	},
	ru = {
		["Account"] = "Аккаунт",
		["Key status"] = "Статус ключа",
		["Expires"] = "Истекает",
		["Time left"] = "Осталось",
		["Active"] = "Активен",
		["Expired"] = "Истёк",
		["Never"] = "Никогда",
		["No key"] = "Нет ключа",
		["No key required"] = "Ключ не требуется",
		["%d days"] = "%d дн.",
		["%d hours"] = "%d ч.",
		["Less than an hour"] = "Меньше часа",
	},
	vi = {
		["Account"] = "Tài khoản",
		["Key status"] = "Trạng thái key",
		["Expires"] = "Hết hạn",
		["Time left"] = "Thời gian còn lại",
		["Active"] = "Đang hoạt động",
		["Expired"] = "Đã hết hạn",
		["Never"] = "Không bao giờ",
		["No key"] = "Không có key",
		["No key required"] = "Không cần key",
		["%d days"] = "%d ngày",
		["%d hours"] = "%d giờ",
		["Less than an hour"] = "Chưa đến một giờ",
	},
	fr = {
		["Account"] = "Compte",
		["Key status"] = "État de la clé",
		["Expires"] = "Expire le",
		["Time left"] = "Temps restant",
		["Active"] = "Active",
		["Expired"] = "Expirée",
		["Never"] = "Jamais",
		["No key"] = "Aucune clé",
		["No key required"] = "Aucune clé requise",
		["%d days"] = "%d jours",
		["%d hours"] = "%d heures",
		["Less than an hour"] = "Moins d'une heure",
	},
}) do
	if i18n.strings[code] then
		for key, text in pairs(extra) do i18n.strings[code][key] = text end
	end
end
for code, extra in pairs({
	pl = {
		["Mobile"] = "Mobilne",
		["Updated"] = "Zaktualizowane",
		["Search RScripts"] = "Szukaj w RScripts",
		["Search HaxHell"] = "Szukaj w HaxHell",
		["Scripts from rscripts.net"] = "Skrypty z rscripts.net",
		["Scripts from haxhell.com"] = "Skrypty z haxhell.com",
	},
	de = {
		["Mobile"] = "Mobil",
		["Updated"] = "Aktualisiert",
		["Search RScripts"] = "RScripts durchsuchen",
		["Search HaxHell"] = "HaxHell durchsuchen",
		["Scripts from rscripts.net"] = "Skripte von rscripts.net",
		["Scripts from haxhell.com"] = "Skripte von haxhell.com",
	},
	es = {
		["Mobile"] = "Móvil",
		["Updated"] = "Actualizados",
		["Search RScripts"] = "Buscar en RScripts",
		["Search HaxHell"] = "Buscar en HaxHell",
		["Scripts from rscripts.net"] = "Scripts de rscripts.net",
		["Scripts from haxhell.com"] = "Scripts de haxhell.com",
	},
	pt = {
		["Mobile"] = "Mobile",
		["Updated"] = "Atualizados",
		["Search RScripts"] = "Buscar no RScripts",
		["Search HaxHell"] = "Buscar no HaxHell",
		["Scripts from rscripts.net"] = "Scripts de rscripts.net",
		["Scripts from haxhell.com"] = "Scripts de haxhell.com",
	},
	ru = {
		["Mobile"] = "Мобильные",
		["Updated"] = "Обновлённые",
		["Search RScripts"] = "Поиск в RScripts",
		["Search HaxHell"] = "Поиск в HaxHell",
		["Scripts from rscripts.net"] = "Скрипты с rscripts.net",
		["Scripts from haxhell.com"] = "Скрипты с haxhell.com",
	},
	vi = {
		["Mobile"] = "Di động",
		["Updated"] = "Mới cập nhật",
		["Search RScripts"] = "Tìm trên RScripts",
		["Search HaxHell"] = "Tìm trên HaxHell",
		["Scripts from rscripts.net"] = "Script từ rscripts.net",
		["Scripts from haxhell.com"] = "Script từ haxhell.com",
	},
	fr = {
		["Mobile"] = "Mobile",
		["Updated"] = "Mis à jour",
		["Search RScripts"] = "Rechercher sur RScripts",
		["Search HaxHell"] = "Rechercher sur HaxHell",
		["Scripts from rscripts.net"] = "Scripts de rscripts.net",
		["Scripts from haxhell.com"] = "Scripts de haxhell.com",
	},
}) do
	if i18n.strings[code] then
		for key, text in pairs(extra) do i18n.strings[code][key] = text end
	end
end
for code, text in pairs({
	pl = "Pobierz klucz od Mitvia i wklej go tutaj.",
	de = "Hol dir einen Schlüssel von Mitvia und füge ihn hier ein.",
	es = "Consigue una clave de Mitvia y pégala aquí.",
	pt = "Pegue uma chave do Mitvia e cole aqui.",
	ru = "Получите ключ от Mitvia и вставьте его сюда.",
	vi = "Lấy key từ Mitvia rồi dán vào đây.",
	fr = "Obtenez une clé auprès de Mitvia et collez-la ici.",
}) do
	if i18n.strings[code] then i18n.strings[code]["Get a key from Mitvia and paste it here."] = text end
end
for code, text in pairs({
	pl = "Nic nowego",
	de = "Nichts Neues",
	es = "Nada nuevo",
	pt = "Nada de novo",
	ru = "Ничего нового",
	vi = "Không có gì mới",
	fr = "Rien de nouveau",
}) do
	if i18n.strings[code] then i18n.strings[code]["Nothing new"] = text end
end
for key, texts in pairs({
	["1 day"] = { pl = "1 dzień", de = "1 Tag", es = "1 día", pt = "1 dia", ru = "1 день", vi = "1 ngày", fr = "1 jour" },
	["1 hour"] = { pl = "1 godzina", de = "1 Stunde", es = "1 hora", pt = "1 hora", ru = "1 час", vi = "1 giờ", fr = "1 heure" },
	["Translations may not be 100% accurate"] = { pl = "Tłumaczenie może nie być w 100% poprawne", de = "Übersetzung evtl. nicht 100 % korrekt", es = "La traducción puede no ser 100 % correcta", pt = "A tradução pode não estar 100% correta", ru = "Перевод может быть не на 100% точным", vi = "Bản dịch có thể chưa chính xác 100%", fr = "La traduction peut ne pas être 100 % exacte" },
	["Downloading necessary files"] = { pl = "Pobieranie potrzebnych plików", de = "Benötigte Dateien werden geladen", es = "Descargando los archivos necesarios", pt = "Baixando os arquivos necessários", ru = "Загрузка необходимых файлов", vi = "Đang tải các tệp cần thiết", fr = "Téléchargement des fichiers nécessaires" },
}) do
	for code, text in pairs(texts) do
		if i18n.strings[code] then i18n.strings[code][key] = text end
	end
end
end

local connections = {}
local destroyed = false
local TEXT_BYTE_LIMIT, DISPLAY_BYTE_LIMIT = 199999, 16000
local HIGHLIGHT_SOURCE_BUDGET, RICH_TEXT_BYTE_BUDGET = 24000, 90000
local function utf8ChunkEnd(text, first, budget)
	local last = math.min(#text, first + budget - 1)
	while last < #text and last >= first do
		local nextByte = string.byte(text, last + 1)
		if not nextByte or nextByte < 128 or nextByte >= 192 then break end
		last -= 1
	end
	return last
end
local function displayText(text)
	local ok, rendered = pcall(tostring, text)
	text = ok and rendered or T("[Unprintable value]")
	if #text <= DISPLAY_BYTE_LIMIT then return text end
	local last = utf8ChunkEnd(text, 1, DISPLAY_BYTE_LIMIT - 64)
	return text:sub(1, last) .. " … " .. T("[%d bytes omitted from this label]", #text - last)
end
local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
	return connection
end

local function make(className, props, parent)
	local object = Instance.new(className)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
		object.ZIndex = parent and parent:IsA("GuiObject") and parent.ZIndex + 1 or 1
	end
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function round(object, radius)
	make("UICorner", { CornerRadius = UDim.new(0, math.floor(radius * 2.4 + 0.5)) }, object)
end

local function label(parent, text, position, size, extra)
	local props = {
		BackgroundTransparency = 1,
		Position = position,
		Size = size,
		Text = displayText(text),
		Font = Enum.Font.Ubuntu,
		TextSize = 12,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}
	for key, value in pairs(extra or {}) do
		props[key] = value
	end
	props.Text = displayText(props.Text)
	return make("TextLabel", props, parent)
end

local function iconBar(parent, color, w, h, cx, cy, rot)
    local bar = make("Frame", {
        Name = "Bar", BackgroundColor3 = color, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cx, cy),
        Size = UDim2.fromScale(w, h), Rotation = rot or 0,
    }, parent)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
    return bar
end
local function iconCircle(parent, color, d, cx, cy)
    local disc = make("Frame", {
        Name = "Disc", BackgroundColor3 = color, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cx, cy),
        Size = UDim2.fromScale(d, d),
    }, parent)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
    return disc
end
local function iconOutline(parent, color, w, h, cx, cy, round, thickness)
    local box = make("Frame", {
        Name = "Outline", BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cx, cy), Size = UDim2.fromScale(w, h),
    }, parent)
    make("UIStroke", { Color = color, Thickness = thickness, Transparency = 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
    if round then make("UICorner", { CornerRadius = round }, box) end
    return box
end
local function iconTriangle(parent, color, cx, cy, w, h, direction, boxSize)
    local clip = make("Frame", {
        Name = "TriClip", BackgroundTransparency = 1, ClipsDescendants = true,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cx, cy), Size = UDim2.fromScale(w, h),
    }, parent)
    local d = boxSize * 1.42
    local anchor, pos
    if direction == "right" then anchor, pos = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5)
    elseif direction == "left" then anchor, pos = Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5)
    elseif direction == "down" then anchor, pos = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0)
    else anchor, pos = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1) end
    make("Frame", {
        Name = "Diamond", BackgroundColor3 = color, BorderSizePixel = 0, Rotation = 45,
        AnchorPoint = anchor, Position = pos, Size = UDim2.fromOffset(d, d),
    }, clip)
    return clip
end

local function drawIcon(frame, kind, color, size)
    local sz = size or 24
    local th = math.max(1.2, sz * 0.07)
    if kind == "home" then
        iconTriangle(frame, color, 0.5, 0.3, 0.64, 0.46, "up", sz * 0.30)
        iconOutline(frame, color, 0.56, 0.4, 0.5, 0.72, UDim.new(0, 2), th)
        iconBar(frame, color, 0.14, 0.2, 0.5, 0.86, 0)
    elseif kind == "editor" then
        iconBar(frame, color, 0.28, 0.095, 0.30, 0.37, -38)
        iconBar(frame, color, 0.28, 0.095, 0.30, 0.63, 38)
        iconBar(frame, color, 0.28, 0.095, 0.70, 0.37, 38)
        iconBar(frame, color, 0.28, 0.095, 0.70, 0.63, -38)
    elseif kind == "scripts" or kind == "file" then
        iconBar(frame, color, 0.72, 0.095, 0.5, 0.28, 0)
        iconBar(frame, color, 0.72, 0.095, 0.5, 0.5, 0)
        iconBar(frame, color, 0.48, 0.095, 0.38, 0.72, 0)
    elseif kind == "workspace" then
        iconOutline(frame, color, 0.8, 0.66, 0.5, 0.48, UDim.new(0, 3), th)
        iconBar(frame, color, 0.2, 0.08, 0.35, 0.40, -35)
        iconBar(frame, color, 0.2, 0.08, 0.35, 0.56, 35)
        iconBar(frame, color, 0.22, 0.08, 0.60, 0.56, 0)
    elseif kind == "settings" then
        iconCircle(frame, color, 0.38, 0.5, 0.5)
        for tooth = 0, 5 do
            iconBar(frame, color, 0.2, 0.17, 0.5, 0.5, tooth * 60)
        end
        iconCircle(frame, color, 0.16, 0.5, 0.5)
    elseif kind == "paste" then
        iconOutline(frame, color, 0.58, 0.72, 0.5, 0.56, UDim.new(0, 3), th)
        iconBar(frame, color, 0.3, 0.09, 0.5, 0.18, 0)
        iconBar(frame, color, 0.36, 0.06, 0.5, 0.48, 0)
        iconBar(frame, color, 0.36, 0.06, 0.5, 0.64, 0)
    elseif kind == "clear" or kind == "close" then
        iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, 45)
        iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, -45)
    elseif kind == "play" then
        iconTriangle(frame, color, 0.46, 0.5, 0.5, 0.62, "right", sz * 0.42)
    elseif kind == "plus" then
        iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, 0)
        iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, 90)
    elseif kind == "save" then
        iconOutline(frame, color, 0.62, 0.68, 0.5, 0.52, UDim.new(0, 3), th)
        iconBar(frame, color, 0.32, 0.12, 0.5, 0.26, 0)
        iconOutline(frame, color, 0.26, 0.2, 0.38, 0.68, UDim.new(0, 2), th * 0.85)
    elseif kind == "copy" then
        iconOutline(frame, color, 0.5, 0.56, 0.42, 0.42, UDim.new(0, 3), th)
        iconOutline(frame, color, 0.5, 0.56, 0.58, 0.58, UDim.new(0, 3), th)
    elseif kind == "profile" then
        iconCircle(frame, color, 0.32, 0.5, 0.33)
        local shoulders = make("Frame", {
            Name = "Shoulders", BackgroundColor3 = color, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromScale(0.68, 0.4),
        }, frame)
        make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, shoulders)
    else
        iconBar(frame, color, 0.4, 0.11, 0.42, 0.38, 45)
        iconBar(frame, color, 0.4, 0.11, 0.42, 0.62, -45)
    end
end

-- ===================== Mitvia module system =====================
-- Icons live as individual, human-editable files under Mitvia/Modules/Icons/.
-- Each file is written to disk ONLY the first time (if it does not already
-- exist), so any edits you make on disk are kept across runs -- this script
-- never overwrites a file that is already there. Mitvia/Modules/Icons/init.lua
-- is the loader that reads every *.lua file in that folder and combines them
-- into one table. If file I/O isn't available on this executor, or a module
-- fails to load, the built-in drawIcon() above is used as a safe fallback.
local DEFAULT_ICON_FILES = {
	["Arrow.lua"] = [====[
-- Mitvia Icon Module: Arrow (a ">" chevron made of two short diagonal bars)
return function(ctx)
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		iconBar(frame, color, 0.40, 0.11, 0.42, 0.38, 45)
		iconBar(frame, color, 0.40, 0.11, 0.42, 0.62, -45)
	end
end
]====],
	["Clear.lua"] = [====[
-- Mitvia Icon Module: Clear ("x" made of two crossed bars)
return function(ctx)
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, 45)
		iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, -45)
	end
end
]====],
	["Close.lua"] = [====[
-- Mitvia Icon Module: Close (identical glyph to Clear, kept separate so it can be
-- restyled independently later, e.g. with a circular backdrop)
return function(ctx)
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, 45)
		iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, -45)
	end
end
]====],
	["CodeIcon.lua"] = [====[
-- Mitvia Icon Module: Code ("</>")
-- Draws two chevrons made out of four short diagonal bars.
return function(ctx)
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		iconBar(frame, color, 0.28, 0.095, 0.30, 0.37, -38)
		iconBar(frame, color, 0.28, 0.095, 0.30, 0.63, 38)
		iconBar(frame, color, 0.28, 0.095, 0.70, 0.37, 38)
		iconBar(frame, color, 0.28, 0.095, 0.70, 0.63, -38)
	end
end
]====],
	["Copy.lua"] = [====[
-- Mitvia Icon Module: Copy (two overlapping outlined rectangles)
return function(ctx)
	local iconOutline = ctx.iconOutline
	return function(frame, color, size)
		local sz = size or 24
		local thickness = math.max(1.2, sz * 0.07)
		iconOutline(frame, color, 0.50, 0.56, 0.42, 0.42, UDim.new(0, 3), thickness)
		iconOutline(frame, color, 0.50, 0.56, 0.58, 0.58, UDim.new(0, 3), thickness)
	end
end
]====],
	["Home.lua"] = [====[
-- Mitvia Icon Module: Home
-- Draws a simple house glyph: a triangular roof, an outlined body, and a door.
return function(ctx)
	local iconTriangle = ctx.iconTriangle
	local iconOutline = ctx.iconOutline
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		local sz = size or 24
		local thickness = math.max(1.2, sz * 0.07)
		iconTriangle(frame, color, 0.5, 0.30, 0.64, 0.46, "up", sz * 0.30)
		iconOutline(frame, color, 0.56, 0.40, 0.5, 0.72, UDim.new(0, 2), thickness)
		iconBar(frame, color, 0.14, 0.20, 0.5, 0.86, 0)
	end
end
]====],
	["Paste.lua"] = [====[
-- Mitvia Icon Module: Paste (a clipboard with a top tab and two content lines)
return function(ctx)
	local iconOutline = ctx.iconOutline
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		local sz = size or 24
		local thickness = math.max(1.2, sz * 0.07)
		iconOutline(frame, color, 0.58, 0.72, 0.5, 0.56, UDim.new(0, 3), thickness)
		iconBar(frame, color, 0.30, 0.09, 0.5, 0.18, 0)
		iconBar(frame, color, 0.36, 0.06, 0.5, 0.48, 0)
		iconBar(frame, color, 0.36, 0.06, 0.5, 0.64, 0)
	end
end
]====],
	["Play.lua"] = [====[
-- Mitvia Icon Module: Play (a true triangle, built by clipping a rotated square)
return function(ctx)
	local iconTriangle = ctx.iconTriangle
	return function(frame, color, size)
		local sz = size or 24
		iconTriangle(frame, color, 0.46, 0.5, 0.5, 0.62, "right", sz * 0.42)
	end
end
]====],
	["Plus.lua"] = [====[
-- Mitvia Icon Module: Plus ("+" made of two crossed bars)
return function(ctx)
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, 0)
		iconBar(frame, color, 0.74, 0.12, 0.5, 0.5, 90)
	end
end
]====],
	["Profile.lua"] = [====[
-- Mitvia Icon Module: Profile (a head circle plus rounded shoulders)
return function(ctx)
	local iconCircle = ctx.iconCircle
	local make = ctx.make
	return function(frame, color, size)
		iconCircle(frame, color, 0.32, 0.5, 0.33)
		local shoulders = make("Frame", {
			Name = "Shoulders", BackgroundColor3 = color, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82),
			Size = UDim2.fromScale(0.68, 0.40),
		}, frame)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, shoulders)
	end
end
]====],
	["Save.lua"] = [====[
-- Mitvia Icon Module: Save (a floppy-disk silhouette: outline, slider and label window)
return function(ctx)
	local iconOutline = ctx.iconOutline
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		local sz = size or 24
		local thickness = math.max(1.2, sz * 0.07)
		iconOutline(frame, color, 0.62, 0.68, 0.5, 0.52, UDim.new(0, 3), thickness)
		iconBar(frame, color, 0.32, 0.12, 0.5, 0.26, 0)
		iconOutline(frame, color, 0.26, 0.20, 0.38, 0.68, UDim.new(0, 2), thickness * 0.85)
	end
end
]====],
	["Scripts.lua"] = [====[
-- Mitvia Icon Module: Scripts (a short document/list glyph)
return function(ctx)
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		iconBar(frame, color, 0.72, 0.095, 0.5, 0.28, 0)
		iconBar(frame, color, 0.72, 0.095, 0.5, 0.50, 0)
		iconBar(frame, color, 0.48, 0.095, 0.38, 0.72, 0)
	end
end
]====],
	["Settings.lua"] = [====[
-- Mitvia Icon Module: Settings (a gear made of a hub, six teeth and a center hole)
return function(ctx)
	local iconCircle = ctx.iconCircle
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		iconCircle(frame, color, 0.38, 0.5, 0.5)
		for tooth = 0, 5 do
			iconBar(frame, color, 0.20, 0.17, 0.5, 0.5, tooth * 60)
		end
		iconCircle(frame, color, 0.16, 0.5, 0.5)
	end
end
]====],
	["Workspace.lua"] = [====[
-- Mitvia Icon Module: Workspace (a terminal window with a ">" prompt)
return function(ctx)
	local iconOutline = ctx.iconOutline
	local iconBar = ctx.iconBar
	return function(frame, color, size)
		local sz = size or 24
		local thickness = math.max(1.2, sz * 0.07)
		iconOutline(frame, color, 0.80, 0.66, 0.5, 0.48, UDim.new(0, 3), thickness)
		iconBar(frame, color, 0.20, 0.08, 0.35, 0.40, -35)
		iconBar(frame, color, 0.20, 0.08, 0.35, 0.56, 35)
		iconBar(frame, color, 0.22, 0.08, 0.60, 0.56, 0)
	end
end
]====],
	["err.txt"] = [====[
]====],
	["init.lua"] = [====[
-- Mitvia Icon Loader
-- Scans Mitvia/Modules/Icons for *.lua files (except itself), loads each one
-- with loadstring, calls it with a shared context table (ctx) so every icon
-- file can reuse the drawing primitives (iconBar, iconCircle, iconOutline,
-- iconTriangle, make) without redefining them, and collects the resulting
-- draw(frame, color, size) functions into one table keyed by file name
-- (lower-cased, without the .lua extension) -- e.g. Home.lua -> draw.home.
local Icons = {}

local ROOT = "Mitvia/Modules/Icons"

function Icons.load(ctx)
	local draw = {}
	local ok, files = pcall(function()
		if type(listfiles) ~= "function" or type(isfolder) ~= "function" or not isfolder(ROOT) then
			return nil
		end
		return listfiles(ROOT)
	end)
	if not ok or not files then
		return draw
	end
	for _, path in ipairs(files) do
		local name = path:match("([^/\\]+)%.lua$")
		if name and name:lower() ~= "init" then
			local okRead, source = pcall(readfile, path)
			if okRead and type(source) == "string" then
				local chunk, compileError = loadstring(source, "=" .. name)
				if chunk then
					local okFactory, factory = pcall(chunk)
					if okFactory and type(factory) == "function" then
						local okBuild, drawFn = pcall(factory, ctx)
						if okBuild and type(drawFn) == "function" then
							draw[name:lower()] = drawFn
						end
					end
				end
			end
		end
	end
	return draw
end

return Icons
]====],
}
local ICON_ROOT = "Mitvia/Modules/Icons"
pcall(function()
	if type(makefolder) ~= "function" or type(writefile) ~= "function" or type(isfile) ~= "function" then return end
	if type(isfolder) == "function" and not isfolder(ICON_ROOT) then makefolder(ICON_ROOT) end
	for filename, content in pairs(DEFAULT_ICON_FILES) do
		local path = ICON_ROOT .. "/" .. filename
		if not isfile(path) then writefile(path, content) end
	end
end)

local KIND_TO_FILE = { editor = "codeicon" }
local moduleDraw = {}
pcall(function()
	if type(readfile) ~= "function" or type(loadstring) ~= "function" then return end
	local initPath = ICON_ROOT .. "/init.lua"
	if type(isfile) ~= "function" or not isfile(initPath) then return end
	local loaderChunk = loadstring(readfile(initPath), "=IconLoader")
	if not loaderChunk then return end
	local ok, Icons = pcall(loaderChunk)
	if not ok or type(Icons) ~= "table" or type(Icons.load) ~= "function" then return end
	local iconCtx = { iconBar = iconBar, iconCircle = iconCircle, iconOutline = iconOutline, iconTriangle = iconTriangle, make = make }
	local okLoad, loaded = pcall(Icons.load, iconCtx)
	if okLoad and type(loaded) == "table" then moduleDraw = loaded end
end)
-- =================== end Mitvia module system =====================

local ICON_ORDER = { "home", "editor", "scripts", "workspace", "settings", "paste", "clear", "play", "close", "plus", "save", "copy", "profile", "arrow" }
local ICON_OFFSETS = {}
for index, name in ipairs(ICON_ORDER) do
    ICON_OFFSETS[name] = Vector2.new(((index - 1) % 4) * 104 + 4, math.floor((index - 1) / 4) * 104 + 4)
end
local iconAsset = mitvia.asset("icons")
local cleanupIcons = function() end
local function icon(parent, kind, color, size)
    if kind == "file" then kind = "scripts" end
    kind = ICON_OFFSETS[kind] and kind or "play"
    local frame = make("Frame", {
        Name = kind .. "Icon", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size or 24, size or 24),
        BackgroundTransparency = 1,
    }, parent)
    if iconAsset then
        make("ImageLabel", {
            Name = "IconImage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
            Image = iconAsset, ImageRectOffset = ICON_OFFSETS[kind],
            ImageRectSize = Vector2.new(96, 96), ImageColor3 = color or C.text,
            ScaleType = Enum.ScaleType.Stretch,
        }, frame)
    else
        local fileKey = KIND_TO_FILE[kind] or kind
        local custom = moduleDraw[fileKey]
        local okCustom = custom and select(1, pcall(custom, frame, color or C.text, size or 24))
        if not okCustom then
            for _, child in ipairs(frame:GetChildren()) do child:Destroy() end
            drawIcon(frame, kind, color or C.text, size)
        end
    end
    return frame
end

local mitviaLogo
do
local LOGO_ROWS = {}
do
	for row = 1, 22 do
		local depth = math.min((row - 1) / 13, 1)
		local left, right = 0.1 + depth * 0.4, 0.9 - depth * 0.4
		local raw = { { 0, 0.2 }, { left - 0.1, left + 0.1 }, { right - 0.1, right + 0.1 }, { 0.8, 1 } }
		table.sort(raw, function(a, b) return a[1] < b[1] end)
		local merged = {}
		for _, span in ipairs(raw) do
			local last = merged[#merged]
			if last and span[1] <= last[2] then last[2] = math.max(last[2], span[2]) else table.insert(merged, { span[1], span[2] }) end
		end
		LOGO_ROWS[row] = merged
	end
end

local logoAsset = mitvia.asset("mark")
mitviaLogo = function(parent, position, size, transparency)
	local mark = make("Frame", { Name = "MitviaLogo", Position = position, Size = size, BackgroundTransparency = 1 }, parent)
	make("UIAspectRatioConstraint", { AspectRatio = 752 / 670, DominantAxis = Enum.DominantAxis.Width }, mark)
	if logoAsset then
		make("ImageLabel", { Name = "Image", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = logoAsset, ImageColor3 = C.logo, ImageTransparency = transparency or 0, ScaleType = Enum.ScaleType.Fit }, mark)
		return mark
	end
	for rowIndex, spans in ipairs(LOGO_ROWS) do
		for _, span in ipairs(spans) do
			make("Frame", {
				Position = UDim2.fromScale(span[1], (rowIndex - 1) / #LOGO_ROWS),
				Size = UDim2.new(span[2] - span[1], 0, 1 / #LOGO_ROWS, 0.3),
				BackgroundColor3 = C.logo, BackgroundTransparency = transparency or 0,
			}, mark)
		end
	end
	return mark
end
end
local function stroke(object, transparency)
	make("UIStroke", { Color = C.stroke, Transparency = transparency or 0.72, Thickness = 1 }, object)
end
local function hover(button, base, active, preserveTexture)
	connect(button.MouseEnter, function()
        if preserveTexture then
            local outline = button:FindFirstChildWhichIsA("UIStroke")
            if outline and not outline:GetAttribute("FixedBorder") then TweenService:Create(outline, TweenInfo.new(0.12), { Transparency = 0.18 }):Play() end
            return
        end
        TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = active or C.hover }):Play()
        local backdrop = button:FindFirstChild("ThemeBackdrop")
        if backdrop then TweenService:Create(backdrop, TweenInfo.new(0.12), { BackgroundTransparency = 0.18 }):Play() end
    end)
	connect(button.MouseLeave, function()
        if preserveTexture then
            local outline = button:FindFirstChildWhichIsA("UIStroke")
            if outline and not outline:GetAttribute("FixedBorder") then TweenService:Create(outline, TweenInfo.new(0.16), { Transparency = 0.45 }):Play() end
            return
        end
        TweenService:Create(button, TweenInfo.new(0.16), { BackgroundColor3 = base or C.button }):Play()
        local backdrop = button:FindFirstChild("ThemeBackdrop")
        if backdrop then TweenService:Create(backdrop, TweenInfo.new(0.16), { BackgroundTransparency = 0.05 }):Play() end
    end)
	if preserveTexture then return end
	local rest, lit = base or C.button, active or C.hover
	local pressed = rest.R > 0.6 and rest:Lerp(Color3.new(0, 0, 0), 0.2) or lit:Lerp(Color3.new(1, 1, 1), 0.14)
	local over = false
	connect(button.MouseEnter, function() over = true end)
	connect(button.MouseLeave, function() over = false end)
	connect(button.InputBegan, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(button, TweenInfo.new(0.06), { BackgroundColor3 = pressed }):Play()
	end)
	connect(button.InputEnded, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local mouse = input.UserInputType == Enum.UserInputType.MouseButton1
		TweenService:Create(button, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = mouse and over and lit or rest }):Play()
	end)
end
local function texture(parent, seed)
    local backdrop = make("Frame", { Name = "ThemeBackdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.05 }, parent)
    local corner = parent:FindFirstChildWhichIsA("UICorner")
    if corner then make("UICorner", { CornerRadius = corner.CornerRadius }, backdrop) end
	make("UIGradient", { Rotation = 25, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.gradA), ColorSequenceKeypoint.new(0.52, C.gradB), ColorSequenceKeypoint.new(1, C.gradC) }) }, backdrop)
end

local screen = make("ScreenGui", { Name = randomName(), ResetOnSpawn = false, DisplayOrder = 30, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, uiParent)
local submitted = make("BindableEvent", { Name = "Submit" }, screen)
local registerScriptEvent = make("BindableEvent", { Name = "RegisterScript" }, screen)
local setOpenEvent = make("BindableEvent", { Name = "SetOpen" }, screen)
local readClipboard = make("BindableFunction", { Name = "ReadClipboard" }, screen)
readClipboard.OnInvoke = function()
    local reader = type(getclipboard) == "function" and getclipboard or type(get_clipboard) == "function" and get_clipboard
    if reader then return reader() end
    return nil
end
local HttpService = game:GetService("HttpService")
local prefs = { blur = true, draggable = false, animations = true, notifications = true, topbar = true, fontSize = 10, uiScale = 0.9, version = 2, offsetX = 5, offsetY = 16, launcherX = -1, launcherY = -1, streamer = false, language = "en", languageChosen = false, antiAfk = false, fpsCap = 60, tourSeen = false, fullbright = false, noFog = false, infJump = false, noclip = false, fly = false, flySpeed = 60, walkSpeed = 16, jumpPower = 50, fov = 70, boost = false, theme = "Nebula" }
local savePrefs
do
local SETTINGS_FILE = "Mitvia/settings.json"
pcall(function()
	if type(isfile) ~= "function" or type(readfile) ~= "function" or not isfile(SETTINGS_FILE) then return end
	local stored = HttpService:JSONDecode(readfile(SETTINGS_FILE))
	if type(stored) ~= "table" then return end
	if stored.version ~= prefs.version then stored.fontSize = nil end
	stored.version = prefs.version
	for key, default in pairs(prefs) do
		if type(stored[key]) == type(default) and stored[key] == stored[key] then prefs[key] = stored[key] end
	end
end)
prefs.fontSize = math.clamp(math.floor(prefs.fontSize), 10, 18)
prefs.uiScale = math.clamp(prefs.uiScale, 0.7, 1.3)
if not i18n.names[prefs.language] then prefs.language = "en" end
i18n.language = prefs.language
local savePending = false
savePrefs = function()
	if savePending or type(writefile) ~= "function" then return end
	savePending = true
	task.delay(0.4, function()
		savePending = false
		pcall(function() writefile(SETTINGS_FILE, HttpService:JSONEncode(prefs)) end)
	end)
end
end
local anim = { page = 0, open = 0, blur = 0, tweens = {}, toasts = {}, gameName = tostring(game.PlaceId) }
local function motion(duration, style, direction)
	return TweenInfo.new(prefs.animations and duration or 0, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out)
end
local function tintIcon(frame, color)
	for _, child in ipairs(frame:GetChildren()) do
		if child:IsA("ImageLabel") then
                child.ImageColor3 = color
            elseif child.Name == "Coverage" then
                child.BackgroundColor3 = color
            elseif child:IsA("Frame") then
                if child.BackgroundTransparency < 1 then child.BackgroundColor3 = color end
                local strokeChild = child:FindFirstChildOfClass("UIStroke")
                if strokeChild then strokeChild.Color = color end
                for _, grand in ipairs(child:GetChildren()) do
                    if grand:IsA("Frame") and grand.BackgroundTransparency < 1 then grand.BackgroundColor3 = color end
                end
            end
	end
end
local applyBlur, fit, placeLauncher, applyStreamer
local function maskIdentity(text)
	for _, secret in ipairs({ player.Name, player.DisplayName, tostring(player.UserId) }) do
		if #secret >= 3 then text = (text:gsub((secret:gsub("%p", "%%%0")), T("[hidden]"))) end
	end
	return text
end
local blur = make("BlurEffect", { Name = randomName(), Size = 0, Enabled = false }, Lighting)
pcall(function()
	local env = type(getgenv) == "function" and getgenv() or _G
	table.insert(env.__mitvia, screen)
	table.insert(env.__mitvia, blur)
end)
local root = make("Frame", { Name = "SafeArea", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, screen)
local WINDOW_W, WINDOW_H = 474, 202
local stage = make("Frame", { Name = "LandscapeStage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WINDOW_W, WINDOW_H), BackgroundTransparency = 1 }, root)
local scale = make("UIScale", { Scale = 1 }, stage)
local reveal = make("CanvasGroup", { Name = "Reveal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WINDOW_W + 4, WINDOW_H + 4), BackgroundTransparency = 1, ClipsDescendants = true, Visible = false, ZIndex = 1 }, stage)
local window = make("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WINDOW_W + 4, WINDOW_H + 4), BackgroundTransparency = 1, ZIndex = 2 }, reveal)
local rail = make("Frame", { Name = "Navigation", Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(50, 202), BackgroundColor3 = C.black, ClipsDescendants = true }, window)
round(rail, 7)
stroke(rail)
texture(rail, 73)
local panel = make("Frame", { Name = "Panel", Position = UDim2.fromOffset(58, 2), Size = UDim2.fromOffset(418, 202), BackgroundColor3 = C.black, ClipsDescendants = true }, window)
round(panel, 7)
stroke(panel)
texture(panel, 144)
do
	local gradients = {}
	for _, frame in ipairs({ rail, panel }) do
		local border = make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
		table.insert(gradients, make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.accent), ColorSequenceKeypoint.new(0.5, C.stroke), ColorSequenceKeypoint.new(1, C.accent) }) }, border))
	end
	local last = 0
	connect(RunService.RenderStepped, function()
		if not prefs.animations then return end
		local now = os.clock()
		if now - last < 0.033 then return end
		last = now
		local angle = (now * 50) % 360
		for _, gradient in ipairs(gradients) do gradient.Rotation = angle end
	end)
end
local closeButton = make("TextButton", { Name = "CloseWindow", Position = UDim2.fromOffset(381, 8), Size = UDim2.fromOffset(25, 22), BackgroundColor3 = C.button, Text = "", AutoButtonColor = false, ZIndex = 40 }, panel)
round(closeButton, 4)
stroke(closeButton, 0.85)
make("UIScale", { Scale = 0.6 }, icon(closeButton, "close", C.active))
hover(closeButton, C.button, Color3.fromRGB(150, 52, 60))
local grabber = make("TextButton", { Name = "DragHandle", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -3), Size = UDim2.fromOffset(120, 15), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 20 }, stage)
do
local grabberPill = make("Frame", { Name = "Pill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(46, 5), BackgroundColor3 = C.black }, grabber)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, grabberPill)
make("UIStroke", { Color = C.stroke, Transparency = 0.35, Thickness = 1 }, grabberPill)
connect(grabber.MouseEnter, function() TweenService:Create(grabberPill, motion(0.15), { Size = UDim2.fromOffset(64, 6) }):Play() end)
connect(grabber.MouseLeave, function() TweenService:Create(grabberPill, motion(0.2), { Size = UDim2.fromOffset(46, 5) }):Play() end)
end
local launcher = make("TextButton", { Name = "Launcher", Position = UDim2.new(1, -60, 0, 64), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = "", Visible = false, AutoButtonColor = false, Active = true, ZIndex = 50 }, root)
local launcherPlate = make("Frame", { Name = "Plate", Size = UDim2.fromOffset(44, 44), BackgroundColor3 = C.plate, ZIndex = 1 }, launcher)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, launcherPlate)
do
	local overlay = make("Frame", { Name = "StateOverlay", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 2 }, launcher)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, overlay)
	local mark = mitviaLogo(launcher, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(22, 20))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	connect(launcher.MouseEnter, function() TweenService:Create(overlay, motion(0.12), { BackgroundTransparency = 0.88 }):Play() end)
	connect(launcher.MouseLeave, function() TweenService:Create(overlay, motion(0.16), { BackgroundTransparency = 1 }):Play() end)
end
local notify
do
local toastHolder = make("Frame", { Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 70 }, root)
anim.toastScale = make("UIScale", { Scale = 1 }, toastHolder)
local TOAST_COLORS = { success = C.success, error = Color3.fromRGB(227, 139, 146), info = C.active }
local function layoutToasts()
	for index, toast in ipairs(anim.toasts) do
		TweenService:Create(toast, motion(0.3, Enum.EasingStyle.Quad), { Position = UDim2.fromOffset(0, (index - 1) * 32 - 6) }):Play()
	end
end
local function dismissLater(toast)
	local turn = (toast:GetAttribute("Turn") or 0) + 1
	toast:SetAttribute("Turn", turn)
	local timer = toast:FindFirstChild("Timer", true)
	if timer and prefs.animations then
		timer.Size = UDim2.new(1, 0, 0, 2)
		TweenService:Create(timer, TweenInfo.new(2.6, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
	end
	task.delay(2.6, function()
		local index = table.find(anim.toasts, toast)
		if not index or destroyed or toast:GetAttribute("Turn") ~= turn then return end
		table.remove(anim.toasts, index)
		local tween = TweenService:Create(toast, motion(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = toast.Position - UDim2.fromOffset(0, 10), GroupTransparency = 1 })
		tween.Completed:Connect(function() toast:Destroy() end)
		tween:Play()
		layoutToasts()
	end)
end
notify = function(text, kind)
	anim.statusPending = nil
	if destroyed or not prefs.notifications or not screen.Parent then return end
	text = (displayText(text):gsub("%s+", " "))
	if #text > 90 then text = text:sub(1, utf8ChunkEnd(text, 1, 87)) .. "…" end
	for _, live in ipairs(anim.toasts) do
		if live:GetAttribute("Message") == text then
			dismissLater(live)
			return
		end
	end
	local width = math.min(300, TextService:GetTextSize(text, 11, Enum.Font.Ubuntu, Vector2.new(1000, 100)).X + 24)
	local toast = make("CanvasGroup", { Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(0, -20), Size = UDim2.fromOffset(width + 12, 35), BackgroundTransparency = 1, GroupTransparency = 1 }, toastHolder)
	local tint = TOAST_COLORS[kind] or TOAST_COLORS.info
	for ring = 1, 3 do
		local halo = make("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(width + ring * 2, 23 + ring * 2), BackgroundColor3 = tint, BackgroundTransparency = 0.95, ZIndex = 1 }, toast)
		make("UICorner", { CornerRadius = UDim.new(0, 7 + ring) }, halo)
	end
	local plate = make("CanvasGroup", { Name = "Plate", Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(width, 23), BackgroundColor3 = C.plate, ZIndex = 2 }, toast)
	make("Frame", { Name = "Timer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = tint, BackgroundTransparency = 0.1, Visible = prefs.animations, ZIndex = 3 }, plate)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, plate)
	make("UIStroke", { Color = tint, Transparency = 0.62, Thickness = 1 }, plate)
	label(plate, text, UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, 0), { TextSize = 11, TextColor3 = C.active, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
	toast:SetAttribute("Kind", kind or "info")
	toast:SetAttribute("Message", text)
	table.insert(anim.toasts, 1, toast)
	while #anim.toasts > 2 do table.remove(anim.toasts):Destroy() end
	layoutToasts()
	TweenService:Create(toast, motion(0.3, Enum.EasingStyle.Quad), { GroupTransparency = 0 }):Play()
	dismissLater(toast)
end
connect(make("BindableEvent", { Name = "Notify" }, screen).Event, notify)
end
local pages = {}
for _, name in ipairs({ "home", "editor", "scripts", "workspace", "settings", "account" }) do
	pages[name] = make("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = name == "editor", ZIndex = 5 }, panel)
end
local navButtons, navIcons = {}, {}
local currentPage, isOpen, blurEnabled = "editor", false, prefs.blur
local fontSize, lineHeight = prefs.fontSize, 1.40
local lastCursorChange = os.clock()
local rememberedCursor, rememberedSelection = #SAMPLE + 1, -1
local requestedFocusRestore, focusGeneration = nil, 0
local showPage, executeSource
local cancelClipboardRequest, catalog
local clipboardBusy, clipboardPending, clipboardGeneration = false, false, 0
local tabBar = make("ScrollingFrame", { Name = "ScriptTabs", Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(247, 22), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 2, ScrollBarImageColor3 = C.hover, ScrollingDirection = Enum.ScrollingDirection.X }, pages.editor)
local addTabButton = make("TextButton", { Name = "NewTab", Position = UDim2.fromOffset(352, 8), Size = UDim2.fromOffset(25, 22), BackgroundColor3 = C.button, Text = "", AutoButtonColor = false }, pages.editor)
round(addTabButton, 4)
hover(addTabButton)
local addTabIcon = icon(addTabButton, "plus", C.active)
make("UIScale", { Scale = 0.6 }, addTabIcon)
local gutter = make("Frame", { Name = "Gutter", Position = UDim2.fromOffset(12, 37), Size = UDim2.fromOffset(20, 131), BackgroundTransparency = 1, ClipsDescendants = true }, pages.editor)
local numbers = label(gutter, "", UDim2.fromOffset(0, 0), UDim2.fromOffset(18, 131), { Name = "LineNumbers", Font = Enum.Font.Code, TextSize = fontSize, LineHeight = lineHeight, TextColor3 = C.lineNumber, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top })
local codeScroll = make("ScrollingFrame", { Name = "CodeScroll", Position = UDim2.fromOffset(36, 37), Size = UDim2.fromOffset(370, 131), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 4, ScrollBarImageColor3 = C.hover, ScrollingDirection = Enum.ScrollingDirection.XY, VerticalScrollBarInset = Enum.ScrollBarInset.Always, HorizontalScrollBarInset = Enum.ScrollBarInset.Always }, pages.editor)
local highlighted = label(codeScroll, "", UDim2.fromOffset(0, 0), UDim2.fromOffset(800, 131), { Name = "Syntax", RichText = true, Font = Enum.Font.Code, TextSize = fontSize, LineHeight = lineHeight, TextColor3 = C.text, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 7 })
local editor = make("TextBox", { Name = "Source", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(800, 131), BackgroundTransparency = 1, Text = SAMPLE, ClearTextOnFocus = false, MultiLine = true, TextEditable = true, ShowNativeInput = true, TextWrapped = false, TextTransparency = 1, Font = Enum.Font.Code, TextSize = fontSize, LineHeight = lineHeight, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 8 }, codeScroll)
local caret = make("Frame", { Name = "Caret", BackgroundColor3 = C.active, Size = UDim2.fromOffset(1, fontSize + 2), Visible = false, ZIndex = 9 }, codeScroll)
anim.lineBand = make("Frame", { Name = "CurrentLine", Size = UDim2.fromOffset(376, fontSize * lineHeight), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.955, Visible = false }, make("Frame", { Name = "CurrentLineClip", Position = UDim2.fromOffset(30, 35), Size = UDim2.fromOffset(376, 133), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 0 }, pages.editor))
make("UICorner", { CornerRadius = UDim.new(0, 4) }, anim.lineBand)
local selectionFrames = {}
local sourceLines = {}
local lineStep = fontSize * lineHeight
local syncGutter

local highlight
do
local function escape(text)
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;"))
end

local KEYWORDS = {}
for word in ("and break do else elseif end export for function if in local not or repeat return then type until while continue"):gmatch("%S+") do
	KEYWORDS[word] = true
end
local LITERALS = { ["true"] = true, ["false"] = true, ["nil"] = true }
local BUILTINS = { print = true, warn = true, pairs = true, ipairs = true, tostring = true, tonumber = true, math = true, string = true, table = true, task = true }

highlight = function(source)
	if #source > HIGHLIGHT_SOURCE_BUDGET then return nil end
	local output, index, outputBytes = {}, 1, 0
	while index <= #source do
		local rest = source:sub(index)
		local token, color, consumed
		local comment = rest:sub(1, 2) == "--"
		local bracketStart = comment and 3 or 1
		local equals = rest:sub(bracketStart):match("^%[(=*)%[")
		if equals then
			local openingLength = bracketStart + #equals + 1
			local _, last = rest:find("]" .. equals .. "]", openingLength + 1, true)
			token = rest:sub(1, last or #rest)
			color = comment and "#689748" or "#B68A63"
		elseif comment then
			token = rest:match("^[^\n]*")
			color = "#689748"
		elseif rest:sub(1, 1) == '"' or rest:sub(1, 1) == "'" or rest:sub(1, 1) == "`" then
			local quote, cursor = rest:sub(1, 1), 2
			while cursor <= #rest do
				local character = rest:sub(cursor, cursor)
				if character == "\\" then
					cursor += 2
				elseif character == quote then
					cursor += 1
					break
				else
					cursor += 1
				end
			end
			token, color = rest:sub(1, cursor - 1), "#B68A63"
		elseif rest:match("^[%a_]") then
			token = rest:match("^[%w_]+")
			if KEYWORDS[token] then
				color = "#BA83BE"
			elseif LITERALS[token] then
				color = "#65A8D1"
			elseif BUILTINS[token] then
				color = "#C4BF8A"
			else
				color = "#9FC6D3"
			end
		elseif rest:match("^%d") or rest:match("^%.%d") then
			token = rest:match("^0[xX][%da-fA-F_]+") or rest:match("^0[bB][01_]+") or rest:match("^%d[%d_]*%.?[%d_]*[eE][%+%-]?[%d_]+") or rest:match("^%.?%d[%d_]*%.?[%d_]*")
			color = "#A6BC8D"
		else
			token = rest:match("^%s+")
			if not token then
				local valid, nextByte = pcall(utf8.offset, rest, 2)
				consumed = valid and ((nextByte or (#rest + 1)) - 1) or 1
				token = rest:sub(1, consumed)
				if not valid or not pcall(utf8.codepoint, token, 1, #token) then
					token, consumed = utf8.char(0xFFFD), 1
				end
			end
			color = "#A2A2A2"
		end
		local decorated = '<font color="' .. color .. '">' .. escape(token) .. "</font>"
		outputBytes += #decorated
		if outputBytes > RICH_TEXT_BYTE_BUDGET then return nil end
		table.insert(output, decorated)
		index += consumed or #token
	end
	return table.concat(output)
end
end

local textWidth = (function()
    local widthCache, widthCacheOrder, widthCacheSlot, widthCacheFont = {}, {}, 1, nil
    return function(text)
        if widthCacheFont ~= fontSize then
            table.clear(widthCache) table.clear(widthCacheOrder)
            widthCacheSlot, widthCacheFont = 1, fontSize
        end
        local cached = widthCache[text]
        if cached ~= nil then return cached end
        local width = TextService:GetTextSize(text, fontSize, Enum.Font.Code, Vector2.new(1000000, 1000000)).X
        if #text <= 2048 then
            local old = widthCacheOrder[widthCacheSlot]
            if old then widthCache[old] = nil end
            widthCache[text], widthCacheOrder[widthCacheSlot] = width, text
            widthCacheSlot = widthCacheSlot % 512 + 1
        end
        return width
    end
end)()

local function cursorCoordinates(bytePosition)
	local before = editor.Text:sub(1, math.max(0, bytePosition - 1))
	local _, count = before:gsub("\n", "")
	local lastLine = before:match("([^\n]*)$") or ""
	return textWidth(lastLine), count * lineStep
end

local function visibleLineRange()
	local factor = math.max(scale.Scale, 0.05)
	local scroll = codeScroll.CanvasPosition.Y / factor
	local first = math.max(1, math.min(#sourceLines, math.floor(scroll / lineStep) + 1))
	local last = math.min(#sourceLines, math.floor((scroll + codeScroll.AbsoluteWindowSize.Y / factor) / lineStep) + 2)
	return first, last
end
syncGutter = function()
	local first, last = visibleLineRange()
	local digits = {}
	for index = first, last do table.insert(digits, tostring(index)) end
	numbers.Text = table.concat(digits, "\n")
	numbers.Position = UDim2.fromOffset(0, (first - 1) * lineStep - codeScroll.CanvasPosition.Y / math.max(scale.Scale, 0.05))
	numbers.Size = UDim2.fromOffset(gutter.Size.X.Offset - 2, math.max(131, (last - first + 1) * lineStep))
	numbers:SetAttribute("FirstLine", first)
	numbers:SetAttribute("LastLine", last)
end
local function updateSelection(keepViewport)
	lastCursorChange = os.clock()
	for _, frame in ipairs(selectionFrames) do
		frame:Destroy()
	end
	table.clear(selectionFrames)
	local cursor, selected = editor.CursorPosition, editor.SelectionStart
	if cursor < 1 then
		caret.Visible = false
		anim.lineBand.Visible = false
		return
	end
	if editor:IsFocused() then
		rememberedCursor, rememberedSelection = cursor, selected
	end
	local x, y = cursorCoordinates(cursor)
	caret.Position = UDim2.fromOffset(x, y)
	caret.Size = UDim2.fromOffset(1, fontSize + 2)
	anim.lineBand.Parent.Position, anim.lineBand.Parent.Size = UDim2.fromOffset(codeScroll.Position.X.Offset - 2, 35), UDim2.fromOffset(codeScroll.Size.X.Offset + 2, 133)
	anim.lineBand.Position, anim.lineBand.Size, anim.lineBand.Visible = UDim2.fromOffset(0, y + 2 - (lineStep - fontSize) * 0.4 - codeScroll.CanvasPosition.Y / math.max(scale.Scale, 0.05)), UDim2.new(1, 0, 0, lineStep), true
	if editor:IsFocused() and not keepViewport then
		local factor = scale.Scale
		local viewport, scroll = codeScroll.AbsoluteWindowSize, codeScroll.CanvasPosition
		local canvasX, canvasY = x * factor, y * factor
		local nextX, nextY = scroll.X, scroll.Y
		if canvasX < scroll.X then
			nextX = canvasX
		elseif canvasX > scroll.X + viewport.X - 8 * factor then
			nextX = canvasX - viewport.X + 8 * factor
		end
		if canvasY < scroll.Y then
			nextY = canvasY
		elseif canvasY + lineStep * factor > scroll.Y + viewport.Y then
			nextY = canvasY + lineStep * factor - viewport.Y
		end
		codeScroll.CanvasPosition = Vector2.new(math.max(0, nextX), math.max(0, nextY))
	end
	if selected > 0 and cursor ~= selected then
		local first, last = math.min(cursor, selected), math.max(cursor, selected)
		local visibleFirst, visibleLast = visibleLineRange()
		for index = visibleFirst, visibleLast do
			local item = sourceLines[index]
			local startByte = item.startByte
			local endByte = startByte + #item.text
			if first <= endByte and last > startByte then
				local from = math.max(first, startByte) - startByte
				local through = math.min(last, endByte) - startByte
				local left = textWidth(item.text:sub(1, from))
				local right = textWidth(item.text:sub(1, through))
				local selection = make("Frame", {
					Name = "Selection", Position = UDim2.fromOffset(left, (index - 1) * lineStep),
					Size = UDim2.fromOffset(math.max(2, right - left), lineStep), BackgroundColor3 = C.selection,
					BackgroundTransparency = 0.45, ZIndex = 6,
				}, codeScroll)
				table.insert(selectionFrames, selection)
			end
		end
	end
end

local function updateEditor()
	fontSize = math.clamp(fontSize, 10, 18)
	rememberedCursor = math.clamp(rememberedCursor, 1, #editor.Text + 1)
	if rememberedSelection > #editor.Text + 1 then rememberedSelection = -1 end
	editor.TextSize, highlighted.TextSize, numbers.TextSize = fontSize, fontSize, fontSize
	local one = TextService:GetTextSize("M", fontSize, Enum.Font.Code, Vector2.new(1000000, 1000000))
	local two = TextService:GetTextSize("M\nM", fontSize, Enum.Font.Code, Vector2.new(1000000, 1000000))
	lineStep = (two.Y - one.Y) * lineHeight
	if lineStep <= 0 then
		lineStep = fontSize * lineHeight
	end
	table.clear(sourceLines)
	local widest, byte = 0, 1
	for text in (editor.Text .. "\n"):gmatch("(.-)\n") do
		table.insert(sourceLines, { text = text, startByte = byte })
		widest = math.max(widest, textWidth(text))
		byte += #text + 1
	end
	local height = math.max(131, #sourceLines * lineStep + 6)
	local width = math.max(366, widest + 8)
	local size = UDim2.fromOffset(width, height)
	editor.Size, highlighted.Size = size, size
	codeScroll.CanvasSize = size
	local gutterWidth = math.max(16, textWidth(string.rep("8", #tostring(#sourceLines))) + 5)
	gutter.Size = UDim2.fromOffset(gutterWidth, 131)
	codeScroll.Position = UDim2.fromOffset(16 + gutterWidth, 37)
	codeScroll.Size = UDim2.fromOffset(390 - gutterWidth, 131)
	local colorized = highlight(editor.Text)
	highlighted.Text = colorized or ""
	highlighted.Visible = colorized ~= nil
	editor.TextTransparency = colorized and 1 or 0
	editor:SetAttribute("RenderMode", colorized and "Syntax" or "Plain")
	syncGutter()
	updateSelection()
end

local status = label(pages.editor, "", UDim2.fromOffset(12, 174), UDim2.fromOffset(120, 24), { Name = "Status", TextSize = 9, TextWrapped = true, TextColor3 = C.muted, Visible = false })
local statusGeneration = 0
local function showStatus(text, color)
	if destroyed then return end
	statusGeneration += 1
	local generation = statusGeneration
	status.Text, status.TextColor3 = displayText(text), color or C.muted
	if text == T("Running") or text == T("Reading clipboard…") then return end
	anim.statusPending = generation
	task.defer(function()
		if destroyed or anim.statusPending ~= generation then return end
		notify(text, color == C.success and "success" or color ~= nil and color ~= C.muted and "error" or "info")
	end)
end

local function actionButton(parent, name, text, x, width, kind, y, height, textSize, primary, transient)
	local base = primary and C.active or C.button
	local button = make("TextButton", { Name = name, Position = UDim2.fromOffset(x, y or 166), Size = UDim2.fromOffset(width, height or 21), BackgroundColor3 = base, Text = "", AutoButtonColor = false }, parent)
	round(button, 4)
	if not primary then stroke(button, 0.85) end
	local content = make("Frame", { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, button)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, content)
	local holder = make("Frame", { Name = "Icon", Size = UDim2.fromOffset(13, 13), BackgroundTransparency = 1, LayoutOrder = 1 }, content)
	make("UIScale", { Scale = 0.58 }, icon(holder, kind, primary and C.black or C.text))
	local caption = label(content, text, UDim2.new(), UDim2.new(), { AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2, TextSize = textSize or 11, TextColor3 = primary and C.black or C.text, Font = primary and Enum.Font.GothamBold or nil })
	if transient then i18n.apply({ object = caption, key = text, width = width - 28, prop = "Text", icon = holder, size = caption.TextSize }) else localize(caption, text, width - 28, nil, holder) end
	hover(button, base, primary and Color3.new(1, 1, 1) or nil)
	return button
end
local tabs = { { id = 1, name = T("Script %d", 1), source = SAMPLE, cursor = #SAMPLE + 1, selection = -1, scroll = Vector2.zero } }
local nextTabId, activeTabId, switchingTab = 2, 1, false
local nextScriptNumber = 2
local pasteButton, clearButton, executeButton, saveSnippet, editorSave
local tabConnections = {}
local function disconnectList(list)
	for _, connection in ipairs(list) do connection:Disconnect() end
	table.clear(list)
end
local function activeTab()
	for _, tab in ipairs(tabs) do if tab.id == activeTabId then return tab end end
end
local function getActiveSource()
	local tab = activeTab()
	return tab and tab.source or ""
end
local emptyEditor = make("Frame", { Name = "EmptyEditor", Position = UDim2.fromOffset(12, 37), Size = UDim2.fromOffset(394, 131), BackgroundTransparency = 1, Visible = false }, pages.editor)
localize(label(emptyEditor, "No scripts open", UDim2.fromOffset(0, 17), UDim2.fromOffset(394, 22), { TextSize = 13, TextColor3 = C.active, TextXAlignment = Enum.TextXAlignment.Center }), "No scripts open", 394)
localize(label(emptyEditor, "Create a tab to start editing.", UDim2.fromOffset(0, 40), UDim2.fromOffset(394, 19), { TextSize = 11, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Center }), "Create a tab to start editing.", 394)
local createScriptButton = actionButton(emptyEditor, "CreateScript", "New script", 149, 96, "plus", 69, 28, 11)
local function syncEditorAvailability()
	local available = activeTab() ~= nil
	editor.TextEditable = available
	editor.Active = available
	codeScroll.Visible, gutter.Visible, emptyEditor.Visible = available, available, not available
	for _, button in pairs({ pasteButton, clearButton, executeButton, saveSnippet, editorSave }) do
		button.Active = available and not (button == pasteButton and clipboardPending)
		button.Selectable = button.Active
		button.BackgroundTransparency = available and 0 or 0.55
		button:SetAttribute("Disabled", not button.Active)
		for _, child in ipairs(button:GetDescendants()) do
			if child:IsA("TextLabel") then child.TextTransparency = available and 0 or 0.6 end
		end
	end
	if not available then caret.Visible = false end
end
local function saveActiveTab()
	local tab = activeTab()
	if not tab then return end
	tab.source, tab.cursor, tab.selection, tab.scroll = editor.Text, rememberedCursor, rememberedSelection, codeScroll.CanvasPosition
end
local renderTabs, switchTab
switchTab = function(id)
	if cancelClipboardRequest then cancelClipboardRequest() end
	if catalog then catalog.cancel() end
	local chosen
	for _, tab in ipairs(tabs) do if tab.id == id then chosen = tab end end
	if not chosen then return end
	saveActiveTab()
	editor:ReleaseFocus()
	switchingTab = true
	activeTabId = id
	editor.Text = chosen.source
	rememberedCursor, rememberedSelection = chosen.cursor, chosen.selection
	updateEditor()
	codeScroll.CanvasPosition = chosen.scroll
	switchingTab = false
	renderTabs()
end
local function newTab(name, source, handlerId)
	source = source or ""
	if type(source) ~= "string" or #source > TEXT_BYTE_LIMIT then
		showStatus(T("Import rejected: native editor accepts at most %d UTF-8 bytes; current script preserved.", TEXT_BYTE_LIMIT), Color3.fromRGB(227, 139, 146))
		return nil
	end
	local valid, length = pcall(utf8.len, source)
	if not valid or length == nil then
		showStatus(T("Import rejected: source is not valid UTF-8; current script preserved."), Color3.fromRGB(227, 139, 146))
		return nil
	end
	saveActiveTab()
	local id = nextTabId
	nextTabId += 1
	if not name then
		local used = {}
		for _, tab in ipairs(tabs) do used[tab.name] = true end
		repeat name = T("Script %d", nextScriptNumber) nextScriptNumber += 1 until not used[name]
	end
	table.insert(tabs, { id = id, name = tostring(name), source = source, cursor = #source + 1, selection = -1, scroll = Vector2.zero, handlerId = handlerId })
	anim.tabOpened = id
	switchTab(id)
	return id
end
local function closeTab(id)
	if cancelClipboardRequest then cancelClipboardRequest() end
	if catalog then catalog.cancel() end
	saveActiveTab()
	local index
	for i, tab in ipairs(tabs) do if tab.id == id then index = i break end end
	if not index then return end
	local wasActive = id == activeTabId
	anim.tabClosedName = table.remove(tabs, index).name
	anim.tabClosed = index
	if #tabs == 0 then
		nextScriptNumber = 1
		editor:ReleaseFocus()
		switchingTab = true
		activeTabId = nil
		editor.Text = ""
		rememberedCursor, rememberedSelection, requestedFocusRestore = 1, -1, nil
		codeScroll.CanvasPosition = Vector2.zero
		updateEditor()
		switchingTab = false
		renderTabs()
	elseif wasActive then activeTabId = -1 switchTab(tabs[math.min(index, #tabs)].id)
	else renderTabs() end
end
do
local TAB_WIDTH, TAB_PITCH = 84, 88
local function renameTab(tab, button)
	local caption = button:FindFirstChild("Caption")
	if not caption or button:FindFirstChild("Rename") then return end
	caption.Visible = false
	local box = make("TextBox", { Name = "Rename", Position = UDim2.fromOffset(5, 2), Size = UDim2.fromOffset(TAB_WIDTH - 27, 17), BackgroundColor3 = C.black, Text = tab.name, TextColor3 = C.active, TextSize = 11, Font = Enum.Font.Ubuntu, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, button)
	round(box, 3)
	table.insert(tabConnections, box.FocusLost:Connect(function()
		local name = box.Text:gsub("[%z\1-\31\127]", " "):gsub("^%s+", ""):gsub("%s+$", "")
		local valid, count = pcall(utf8.len, name)
		if valid and count and count > 0 then
			if #name > 48 then name = name:sub(1, utf8ChunkEnd(name, 1, 48)) end
			if name ~= tab.name then showStatus(T("Renamed to %s", name)) end
			tab.name = name
		end
		renderTabs()
	end))
	box:CaptureFocus()
	box.SelectionStart, box.CursorPosition = 1, #box.Text + 1
end
renderTabs = function()
	syncEditorAvailability()
	disconnectList(tabConnections)
	for _, child in ipairs(tabBar:GetChildren()) do child:Destroy() end
	local selectedLeft = 0
	local closedAt = prefs.animations and anim.tabClosed or nil
	anim.tabClosed = nil
	if closedAt then
		local ghost = make("Frame", { Name = "Closing", Position = UDim2.fromOffset((closedAt - 1) * TAB_PITCH, 0), Size = UDim2.fromOffset(TAB_WIDTH, 21), BackgroundColor3 = C.tabIdle, ClipsDescendants = true }, tabBar)
		round(ghost, 4)
		local ghostName = label(ghost, anim.tabClosedName or "", UDim2.fromOffset(8, 0), UDim2.fromOffset(TAB_WIDTH - 30, 21), { TextSize = 11, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd })
		TweenService:Create(ghost, motion(0.26), { Size = UDim2.fromOffset(0, 21), BackgroundTransparency = 1 }):Play()
		TweenService:Create(ghostName, motion(0.18), { TextTransparency = 1 }):Play()
	end
	for index, tab in ipairs(tabs) do
		local selected = tab.id == activeTabId
		if selected then selectedLeft = (index - 1) * TAB_PITCH end
		local button = make("TextButton", { Name = "Tab" .. tab.id, Position = UDim2.fromOffset((index - 1) * TAB_PITCH, 0), Size = UDim2.fromOffset(TAB_WIDTH, 21), BackgroundColor3 = selected and C.tabActive or C.tabIdle, Text = "", AutoButtonColor = false }, tabBar)
		round(button, 4)
		stroke(button, selected and 0.34 or 0.88)
		button:SetAttribute("ScriptId", tab.id)
		if closedAt and index >= closedAt then
			button.Position = UDim2.fromOffset(index * TAB_PITCH, 0)
			TweenService:Create(button, motion(0.26), { Position = UDim2.fromOffset((index - 1) * TAB_PITCH, 0) }):Play()
		end
		button:SetAttribute("Selected", selected)
		label(button, tab.name, UDim2.fromOffset(8, 0), UDim2.fromOffset(TAB_WIDTH - 30, 21), { Name = "Caption", TextSize = 11, TextColor3 = selected and C.active or C.muted, TextTruncate = Enum.TextTruncate.AtEnd })
		local close = make("TextButton", { Name = "CloseTab", Position = UDim2.fromOffset(TAB_WIDTH - 21, 2), Size = UDim2.fromOffset(19, 17), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, button)
		make("UIScale", { Scale = 0.58 }, icon(close, "close", selected and C.active or C.text))
		table.insert(tabConnections, button.Activated:Connect(function()
			if tab.id == activeTabId then renameTab(tab, button) else switchTab(tab.id) end
		end))
		table.insert(tabConnections, close.Activated:Connect(function() closeTab(tab.id) end))
		if prefs.animations and tab.id == anim.tabOpened then
			button.ClipsDescendants = true
			button.Size, button.BackgroundTransparency = UDim2.fromOffset(0, 21), 1
			TweenService:Create(button, motion(0.3), { Size = UDim2.fromOffset(TAB_WIDTH, 21), BackgroundTransparency = 0 }):Play()
		end
		table.insert(tabConnections, button.MouseEnter:Connect(function() button.BackgroundColor3 = selected and C.tabActive or C.hover end))
		table.insert(tabConnections, button.MouseLeave:Connect(function() button.BackgroundColor3 = selected and C.tabActive or C.tabIdle end))
	end
	anim.tabOpened = nil
	tabBar.CanvasSize = UDim2.fromOffset(#tabs * TAB_PITCH, 0)
	local viewportWidth = tabBar.AbsoluteWindowSize.X / math.max(scale.Scale, 0.05)
	local offset = tabBar.CanvasPosition.X / math.max(scale.Scale, 0.05)
	if selectedLeft < offset then
		tabBar.CanvasPosition = Vector2.new(selectedLeft * scale.Scale, 0)
	elseif selectedLeft + TAB_WIDTH > offset + viewportWidth then
		tabBar.CanvasPosition = Vector2.new(math.max(0, selectedLeft + TAB_WIDTH - viewportWidth) * scale.Scale, 0)
	end
end
end
connect(addTabButton.Activated, function() newTab(nil, SAMPLE) showStatus(T("New script · tap its tab to rename")) end)
connect(createScriptButton.Activated, function() newTab(nil, SAMPLE) showStatus(T("New script · tap its tab to rename")) end)
editorSave = actionButton(pages.editor, "Save", "Save", 136, 62, "save", 174, 24, 11)
pasteButton = actionButton(pages.editor, "Paste", "Paste", 202, 64, "paste", 174, 24, 11)
clearButton = actionButton(pages.editor, "Clear", "Clear", 270, 64, "clear", 174, 24, 11)
executeButton = actionButton(pages.editor, "Execute", "Run", 338, 68, "play", 174, 24, 11, true)
cancelClipboardRequest = function()
    clipboardGeneration += 1
    clipboardBusy = false
    if not destroyed then syncEditorAvailability() end
end
local function restoreClipboardFocus(cursor, selection)
    if destroyed then return end
    rememberedCursor, rememberedSelection = cursor, selection
    requestedFocusRestore = { cursor = cursor, selection = selection, tabId = activeTabId }
    editor:CaptureFocus()
    editor.CursorPosition, editor.SelectionStart = cursor, selection
end
connect(pasteButton.Activated, function()
    if destroyed or not activeTab() or clipboardPending or currentPage ~= "editor" or not isOpen then return end
    saveActiveTab()
    local source, tabId = getActiveSource(), activeTabId
    local cursor, selection = rememberedCursor, rememberedSelection
    editor:ReleaseFocus()
    clipboardGeneration += 1
    local generation = clipboardGeneration
    clipboardBusy, clipboardPending = true, true
    syncEditorAvailability()
    showStatus(T("Reading clipboard…"))
    task.delay(8, function()
        if generation == clipboardGeneration and clipboardBusy and not destroyed and screen.Parent then
            cancelClipboardRequest()
            showStatus(T("Clipboard read timed out; current script preserved."), Color3.fromRGB(227, 139, 146))
        end
    end)
    task.spawn(function()
        local ok, insertion = pcall(function() return readClipboard:Invoke() end)
        clipboardPending, clipboardBusy = false, false
        if not destroyed and screen.Parent then syncEditorAvailability() end
        if generation ~= clipboardGeneration or destroyed or not screen.Parent or not isOpen or currentPage ~= "editor" or activeTabId ~= tabId or getActiveSource() ~= source or rememberedCursor ~= cursor or rememberedSelection ~= selection then return end
        syncEditorAvailability()
        if not ok then showStatus(T("Clipboard read failed; current script preserved."), Color3.fromRGB(227, 139, 146)) return end
        if insertion == nil then
            restoreClipboardFocus(cursor, selection)
            showStatus(T("Use your Android keyboard's Paste action in this editor."))
            return
        end
        if type(insertion) ~= "string" then showStatus(T("Clipboard rejected: host must return text; current script preserved."), Color3.fromRGB(227, 139, 146)) return end
        local valid, length = pcall(utf8.len, insertion)
        if not valid or length == nil then showStatus(T("Clipboard rejected: text is not valid UTF-8; current script preserved."), Color3.fromRGB(227, 139, 146)) return end
        local first = math.clamp(cursor > 0 and cursor or #source + 1, 1, #source + 1)
        local last = first
        if selection > 0 then first, last = math.min(first, selection), math.max(first, selection) end
        local combined = source:sub(1, first - 1) .. insertion .. source:sub(last)
        if #combined > TEXT_BYTE_LIMIT then showStatus(T("Paste rejected: result exceeds %d UTF-8 bytes. Current script preserved.", TEXT_BYTE_LIMIT), Color3.fromRGB(227, 139, 146)) return end
        valid, length = pcall(utf8.len, combined)
        if not valid or length == nil then showStatus(T("Paste rejected: selection splits a UTF-8 character. Current script preserved."), Color3.fromRGB(227, 139, 146)) return end
        editor.Text = combined
        restoreClipboardFocus(first + #insertion, -1)
        showStatus(T("Inserted %d clipboard bytes", #insertion))
    end)
end)
connect(clearButton.Activated, function() if not activeTab() then return end editor.Text = "" rememberedCursor, rememberedSelection = 1, -1 codeScroll.CanvasPosition = Vector2.zero showStatus(T("Editor cleared")) end)
anim.copyText = function(text)
	local copy = type(setclipboard) == "function" and setclipboard or type(toclipboard) == "function" and toclipboard
	return copy ~= false and pcall(copy, text)
end
anim.history = { applying = false }
anim.history.record = function(tab, text)
	if anim.history.applying or tab.source == text then return end
	tab.undo, tab.redo = tab.undo or {}, tab.redo or {}
	local now = os.clock()
	if now - (tab.editedAt or 0) > 0.6 and #tab.source <= TEXT_BYTE_LIMIT then
		table.insert(tab.undo, tab.source)
		local bytes = 0
		for index = #tab.undo, 1, -1 do
			bytes += #tab.undo[index]
			if bytes > 1500000 or #tab.undo - index >= 60 then
				for _ = 1, index do table.remove(tab.undo, 1) end
				break
			end
		end
	end
	tab.editedAt = now
	table.clear(tab.redo)
end
anim.history.step = function(from, to, done, empty)
	local tab = activeTab()
	local stack = tab and tab[from]
	if not stack or #stack == 0 then showStatus(T(empty)) return end
	tab[to] = tab[to] or {}
	table.insert(tab[to], editor.Text)
	local text = table.remove(stack)
	anim.history.applying = true
	editor.Text = text
	anim.history.applying = false
	tab.source, tab.editedAt = text, 0
	rememberedCursor, rememberedSelection = math.min(rememberedCursor, #text + 1), -1
	showStatus(T(done))
end
do
	local function tool(name, kind, x, rotation, action)
		local button = make("TextButton", { Name = name, Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(25, 22), BackgroundColor3 = C.button, Text = "", AutoButtonColor = false }, pages.editor)
		round(button, 4)
		hover(button)
		local glyph = icon(button, kind, C.active)
		glyph.Rotation = rotation
		make("UIScale", { Scale = 0.6 }, glyph)
		connect(button.Activated, action)
	end
	tool("Undo", "arrow", 265, 180, function() anim.history.step("undo", "redo", "Undone", "Nothing to undo") end)
	tool("Redo", "arrow", 294, 0, function() anim.history.step("redo", "undo", "Redone", "Nothing to redo") end)
	tool("CopyAll", "copy", 323, 0, function()
		local source = activeTab() and editor.Text or ""
		if source == "" then showStatus(T("Nothing to copy")) return end
		if anim.copyText(source) then
			showStatus(T("Script copied"), C.success)
			notify(T("Script copied"), "success")
		else
			showStatus(T("Clipboard is unavailable on this executor"), Color3.fromRGB(227, 139, 146))
		end
	end)
end

mitviaLogo(pages.home, UDim2.fromOffset(16, 12), UDim2.fromOffset(28, 25))
label(pages.home, "Mitvia", UDim2.fromOffset(54, 7), UDim2.fromOffset(150, 22), { TextSize = 18, TextColor3 = C.active, Font = Enum.Font.GothamBold })
label(pages.home, "Welcome back", UDim2.fromOffset(54, 27), UDim2.fromOffset(150, 14), { Name = "Welcome", TextSize = 10, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd })
localize(label(pages.home, "Expires", UDim2.fromOffset(208, 9), UDim2.fromOffset(164, 12), { Name = "KeyCaption", TextSize = 9, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Right, Visible = false }), "Expires", 164)
label(pages.home, "", UDim2.fromOffset(208, 22), UDim2.fromOffset(164, 16), { Name = "KeyTime", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false })
for index, entry in ipairs({ { "editor", "Editor" }, { "scripts", "Scripts" }, { "workspace", "Console" }, { "settings", "Settings" } }) do
	local shortcut = actionButton(pages.home, "Open" .. entry[2], entry[2], 16 + (index - 1) * 98, 92, entry[1], 52, 30, 11)
	connect(shortcut.Activated, function() showPage(entry[1]) end)
end
localize(label(pages.home, "Quick scripts", UDim2.fromOffset(16, 92), UDim2.fromOffset(386, 16), { TextSize = 11, TextColor3 = C.active }), "Quick scripts", 386)
do
	local card = make("Frame", { Name = "Session", Position = UDim2.fromOffset(16, 150), Size = UDim2.fromOffset(386, 40), BackgroundColor3 = C.button }, pages.home)
	round(card, 4)
	stroke(card, 0.87)
	for index, fact in ipairs({ { "Player", "" }, { "Game", "" } }) do
		local x, width = ({ 10, 126 })[index], ({ 108, 110 })[index]
		localize(label(card, fact[1], UDim2.fromOffset(x, 5), UDim2.fromOffset(width, 12), { TextSize = 9, TextColor3 = C.muted }), fact[1], width)
		local value = label(card, fact[2], UDim2.fromOffset(x, 18), UDim2.fromOffset(width, 16), { Name = fact[1], TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd })
	end
	make("Frame", { Name = "Rule", Position = UDim2.fromOffset(244, 8), Size = UDim2.fromOffset(1, 24), BackgroundColor3 = C.hover }, card)
	local readouts = {}
	for _, stat in ipairs({ { "Fps", "FPS", 254, 30 }, { "Ping", "Ping", 290, 40 }, { "PlayerCount", "Players", 336, 44 } }) do
		localize(label(card, stat[2], UDim2.fromOffset(stat[3], 5), UDim2.fromOffset(stat[4], 12), { TextSize = 9, TextColor3 = C.muted }), stat[2], stat[4])
		readouts[stat[1]] = label(card, "-", UDim2.fromOffset(stat[3], 18), UDim2.fromOffset(stat[4], 16), { Name = stat[1], TextSize = 11 })
	end
	local frames, since = 0, os.clock()
	connect(RunService.RenderStepped, function()
		frames += 1
		local elapsed = os.clock() - since
		if elapsed < 1 then return end
		local rate = frames / elapsed
		frames, since = 0, os.clock()
		if destroyed or not isOpen or not pages.home.Visible then return end
		readouts.Fps.Text = string.format("%d", rate + 0.5)
		local ok, ping = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
		readouts.Ping.Text = ok and type(ping) == "number" and string.format("%d ms", ping + 0.5) or "-"
		readouts.PlayerCount.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
	end)
	task.spawn(function()
		local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
		if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" and not destroyed then
			anim.gameName = info.Name
			if applyStreamer then applyStreamer() end
		end
	end)
end

anim.consoleTitle = localize(label(pages.workspace, "Console", UDim2.fromOffset(16, 9), UDim2.fromOffset(180, 20), { TextSize = 14, TextColor3 = C.active, Font = Enum.Font.GothamBold }), "Console")
anim.logCount = function(count) return count == 0 and T("Nothing new") or T("%d messages", count) end
local logCounter = label(pages.workspace, anim.logCount(0), UDim2.fromOffset(82, 10), UDim2.fromOffset(110, 20), { TextSize = 9, TextColor3 = C.muted })
anim.layoutConsole = function()
	logCounter.Position = UDim2.fromOffset(28 + TextService:GetTextSize(anim.consoleTitle.Text, 14, Enum.Font.GothamBold, Vector2.new(1000, 100)).X, 10)
end
anim.layoutConsole()
local autoScrollButton = actionButton(pages.workspace, "AutoScroll", "Follow on", 206, 100, "workspace", 8, 22, 10)
local clearConsole = actionButton(pages.workspace, "ClearConsole", "Clear", 312, 62, "clear", 8, 22, 10)
local logScroll = make("ScrollingFrame", { Name = "ConsoleOutput", Position = UDim2.fromOffset(12, 56), Size = UDim2.fromOffset(394, 140), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.hover, ScrollingDirection = Enum.ScrollingDirection.Y }, pages.workspace)
make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8) }, logScroll)
local logLayout = make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) }, logScroll)
local emptyLog = localize(label(logScroll, "Waiting for Roblox output…", UDim2.fromOffset(0, 0), UDim2.fromOffset(370, 17), { Name = "EmptyConsole", TextSize = 10, TextColor3 = C.muted, LayoutOrder = -1 }), "Waiting for Roblox output…")
local LOG_LIMIT = 500
local logEntries, logSerial, autoScroll = {}, 0, true
local MESSAGE_STYLES = {
	[Enum.MessageType.MessageOutput] = { name = "PRINT", color = Color3.fromRGB(164, 183, 191) },
	[Enum.MessageType.MessageInfo] = { name = "INFO", color = Color3.fromRGB(139, 175, 205) },
	[Enum.MessageType.MessageWarning] = { name = "WARN", color = Color3.fromRGB(224, 185, 118) },
	[Enum.MessageType.MessageError] = { name = "ERROR", color = Color3.fromRGB(227, 139, 146) },
}
local function scrollToOutput()
	if not autoScroll or destroyed or not screen.Parent then return end
	task.defer(function()
		if not destroyed and screen.Parent and autoScroll then logScroll.CanvasPosition = Vector2.new(0, math.max(0, logScroll.AbsoluteCanvasSize.Y - logScroll.AbsoluteWindowSize.Y)) end
	end)
end
anim.logFilter = "all"
anim.logVisible = function(entry)
	local filter, kind = anim.logFilter, entry.messageType
	return filter == "all" or filter == "errors" and kind == Enum.MessageType.MessageError or filter == "warnings" and kind == Enum.MessageType.MessageWarning
		or filter == "output" and (kind == Enum.MessageType.MessageOutput or kind == Enum.MessageType.MessageInfo)
end
local function appendLog(message, messageType, timestamp)
	if destroyed or not screen.Parent then return end
	logSerial += 1
	messageType = messageType or Enum.MessageType.MessageInfo
	message = tostring(message)
	if prefs.streamer then message = maskIdentity(message) end
	local style = MESSAGE_STYLES[messageType] or MESSAGE_STYLES[Enum.MessageType.MessageInfo]
	local row = make("Frame", { Name = "ConsoleMessage" .. logSerial, Size = UDim2.new(1, -4, 0, 16), BackgroundTransparency = 1, LayoutOrder = logSerial }, logScroll)
	local dateOK, timeText = pcall(os.date, "%H:%M:%S", timestamp or os.time())
	label(row, dateOK and timeText or os.date("%H:%M:%S"), UDim2.fromOffset(0, 1), UDim2.fromOffset(40, 16), { TextSize = 9, TextColor3 = C.muted, Font = Enum.Font.Code, TextYAlignment = Enum.TextYAlignment.Top })
	label(row, style.name, UDim2.fromOffset(43, 1), UDim2.fromOffset(32, 16), { TextSize = 9, TextColor3 = style.color, Font = Enum.Font.GothamBold, TextYAlignment = Enum.TextYAlignment.Top })
	local renderLimit, chunkLimit = 1048576, 12000
	local rendered = #message <= renderLimit and message or message:sub(1, utf8ChunkEnd(message, 1, renderLimit))
	local chunks, first, height = {}, 1, 0
	while first <= #rendered do
		local last = utf8ChunkEnd(rendered, first, chunkLimit)
		if last < first then last = math.min(#rendered, first + chunkLimit - 1) end
		local text = rendered:sub(first, last)
		local measured = TextService:GetTextSize(text, 10, Enum.Font.Code, Vector2.new(296, 100000))
		local chunkHeight = math.max(16, measured.Y + 2)
		local chunk = label(row, text, UDim2.fromOffset(76, height), UDim2.new(1, -76, 0, chunkHeight), { Name = "MessageChunk" .. (#chunks + 1), TextSize = 10, TextColor3 = style.color, Font = Enum.Font.Code, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		table.insert(chunks, chunk)
		height += chunkHeight
		first = last + 1
	end
	if #rendered < #message then
		label(row, T("[Console display limit: %d bytes not shown; full message retained.]", #message - #rendered), UDim2.fromOffset(76, height), UDim2.new(1, -76, 0, 30), { Name = "DisplayLimitNotice", TextSize = 9, TextColor3 = C.muted, TextWrapped = true })
		height += 30
	end
	row.Size = UDim2.new(1, -4, 0, math.max(16, height))
	row:SetAttribute("MessageType", style.name)
	local entry = { row = row, message = message, messageType = messageType, chunks = chunks, renderedBytes = #rendered }
	table.insert(logEntries, entry)
	row.Visible = anim.logVisible(entry)
	if prefs.animations and anim.logLive and currentPage == "workspace" and isOpen then
		for _, piece in ipairs(row:GetChildren()) do
			if piece:IsA("TextLabel") then
				local rest = piece.Position
				piece.Position = rest - UDim2.fromOffset(10, 0)
				TweenService:Create(piece, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = rest }):Play()
			end
		end
	end
	local tap = make("TextButton", { Name = "CopyLine", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, row)
	tap.Activated:Connect(function()
		if anim.copyText(message) then notify(T("Line copied"), "success") else notify(T("Clipboard is unavailable on this executor"), "error") end
	end)
	while #logEntries > LOG_LIMIT do table.remove(logEntries, 1).row:Destroy() end
	emptyLog.Visible = false
	logCounter.Text = anim.logCount(#logEntries)
	scrollToOutput()
end
connect(logLayout:GetPropertyChangedSignal("AbsoluteContentSize"), scrollToOutput)
connect(logScroll:GetPropertyChangedSignal("AbsoluteCanvasSize"), scrollToOutput)
connect(clearConsole.Activated, function()
	for _, entry in ipairs(logEntries) do entry.row:Destroy() end
	table.clear(logEntries)
	emptyLog.Visible = true
	logCounter.Text = anim.logCount(0)
	logScroll.CanvasPosition = Vector2.zero
end)
connect(autoScrollButton.Activated, function()
	autoScroll = not autoScroll
	localize(autoScrollButton:FindFirstChildWhichIsA("TextLabel", true), autoScroll and "Follow on" or "Follow off")
	scrollToOutput()
end)
do
	local chips, x = {}, 12
	local function consoleChip(name, key, width, action)
		local button = make("TextButton", { Name = name, Position = UDim2.fromOffset(x, 34), Size = UDim2.fromOffset(width, 18), BackgroundColor3 = C.button, Text = "", TextColor3 = C.muted, TextSize = 10, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, pages.workspace)
		round(button, 4)
		stroke(button, 0.87)
		localize(button, key, width - 8)
		connect(button.Activated, action)
		x += width + 4
		return button
	end
	local listHome = logScroll.Position
	local function choose(filter)
		local changed = anim.logFilter ~= filter
		anim.logFilter = filter
		for name, button in pairs(chips) do
			local on = name == filter
			TweenService:Create(button, motion(0.2), { BackgroundColor3 = on and C.tabActive or C.button, TextColor3 = on and C.active or C.muted }):Play()
			button:SetAttribute("Selected", on)
		end
		for _, entry in ipairs(logEntries) do entry.row.Visible = anim.logVisible(entry) end
		scrollToOutput()
		if changed and prefs.animations then
			logScroll.Position = listHome + UDim2.fromOffset(0, 8)
			TweenService:Create(logScroll, motion(0.24), { Position = listHome }):Play()
		end
	end
	for _, item in ipairs({ { "all", "All", 30 }, { "errors", "Errors", 44 }, { "warnings", "Warnings", 58 }, { "output", "Output", 46 } }) do
		chips[item[1]] = consoleChip("Filter" .. item[2], item[2], item[3], function() choose(item[1]) end)
	end
	x = 406 - 86
	local function saveConsole(lines)
		local path = "Mitvia/Console/console-" .. os.date("%Y-%m-%d_%H-%M-%S") .. ".txt"
		local ok = pcall(function()
			for _, folder in ipairs({ "Mitvia", "Mitvia/Console" }) do
				if type(isfolder) ~= "function" or not isfolder(folder) then makefolder(folder) end
			end
			writefile(path, table.concat(lines, "\n") .. "\n")
		end)
		if ok then notify(T("Console saved · %s", path), "success") else notify(T("Saving files is unavailable on this executor"), "error") end
	end
	local function confirmSave(lines)
		if pages.workspace:FindFirstChild("SaveConfirm") then return end
		local overlay = make("TextButton", { Name = "SaveConfirm", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 60 }, pages.workspace)
		round(overlay, 7)
		local card = make("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(256, 100), BackgroundColor3 = C.black }, overlay)
		round(card, 6)
		stroke(card, 0.6)
		card.Position = UDim2.new(0.5, 0, 0.5, 16)
		TweenService:Create(overlay, motion(0.2), { BackgroundTransparency = 0.45 }):Play()
		TweenService:Create(card, motion(0.28), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
		label(card, T("Save console"), UDim2.fromOffset(14, 10), UDim2.fromOffset(228, 18), { TextSize = 13, TextColor3 = C.active, Font = Enum.Font.GothamBold })
		label(card, T("These logs will be saved in the Workspace folder as: Mitvia -> Console"), UDim2.fromOffset(14, 31), UDim2.fromOffset(228, 30), { TextSize = 10, TextColor3 = C.muted, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		local mark, bucket = #connections, {}
		local dismiss = actionButton(card, "Close", "Close", 14, 110, "close", 68, 22, 10, nil, true)
		local proceed = actionButton(card, "Proceed", "Proceed", 132, 110, "save", 68, 22, 10, true, true)
		while #connections > mark do table.insert(bucket, table.remove(connections)) end
		local function close()
			disconnectList(bucket)
			overlay.Name = "SaveConfirmClosing"
			overlay.Active = false
			TweenService:Create(card, motion(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0.5, 16) }):Play()
			local fade = TweenService:Create(overlay, motion(0.18, Enum.EasingStyle.Linear), { BackgroundTransparency = 1 })
			fade.Completed:Connect(function() overlay:Destroy() end)
			fade:Play()
		end
		table.insert(bucket, dismiss.Activated:Connect(close))
		table.insert(bucket, overlay.Activated:Connect(close))
		table.insert(bucket, proceed.Activated:Connect(function()
			close()
			saveConsole(lines)
		end))
	end
	consoleChip("SaveConsole", "Save all", 86, function()
		local lines = {}
		for _, entry in ipairs(logEntries) do
			if entry.row.Visible then table.insert(lines, "[" .. (MESSAGE_STYLES[entry.messageType] or MESSAGE_STYLES[Enum.MessageType.MessageInfo]).name .. "] " .. entry.message) end
		end
		if #lines == 0 then notify(T("Nothing to save yet")) return end
		if type(writefile) ~= "function" or type(makefolder) ~= "function" then notify(T("Saving files is unavailable on this executor"), "error") return end
		confirmSave(lines)
	end)
	choose("all")
end
do
local seedingLogs, pendingLogs = true, {}
connect(LogService.MessageOut, function(message, messageType)
	if seedingLogs then table.insert(pendingLogs, { message = message, messageType = messageType, timestamp = os.time() })
	else appendLog(message, messageType) end
end)
local historyOK, history = pcall(function() return LogService:GetLogHistory() end)
local seedCounts = {}
if historyOK and type(history) == "table" then
	for index = math.max(1, #history - LOG_LIMIT + 1), #history do
		local entry = history[index]
		if type(entry) == "table" then
			local message, messageType = tostring(entry.message or ""), entry.messageType or Enum.MessageType.MessageOutput
			appendLog(message, messageType, type(entry.timestamp) == "number" and math.floor(entry.timestamp) or nil)
			local key = message .. "\0" .. tostring(messageType)
			seedCounts[key] = (seedCounts[key] or 0) + 1
		end
	end
elseif not historyOK then appendLog(T("History unavailable; new client output will still appear."), Enum.MessageType.MessageInfo) end
task.defer(function()
	seedingLogs = false
	anim.logLive = true
	for _, entry in ipairs(pendingLogs) do
		local key = tostring(entry.message) .. "\0" .. tostring(entry.messageType)
		if (seedCounts[key] or 0) > 0 then seedCounts[key] -= 1 else appendLog(entry.message, entry.messageType, entry.timestamp) end
	end
	table.clear(pendingLogs)
	table.clear(seedCounts)
end)
end

local Sandbox = (function()
local Sandbox = {}
local hostPrint, hostWarn = print, warn
local function fail(message, line)
    error("Sandbox:" .. tostring(line or 1) .. ": " .. message, 0)
end
local function packed(...) return table.pack(...) end
local function truth(value) return value ~= nil and value ~= false end
local LIMITS = { maxSourceBytes = 65536, maxTokens = 12000, maxSteps = 20000, maxOutputLines = 200, maxOutputBytes = 65536, maxCallDepth = 32, maxTableEntries = 10000, maxTables = 256, maxStringBytes = 65536, maxAllocatedStringBytes = 1048576, maxParseDepth = 60 }
local function configuration(options)
    options = options or {}
    if type(options) ~= "table" then fail("Options must be a table") end
    local result = {}
    for key, ceiling in pairs(LIMITS) do
        local value = options[key]
        if value == nil then value = ceiling end
        if type(value) ~= "number" or value ~= value or value < 1 then fail("Invalid budget: " .. key) end
        result[key] = math.min(ceiling, math.floor(value))
    end
    for _, key in ipairs({ "print", "warn" }) do
        if options[key] ~= nil and type(options[key]) ~= "function" then fail(key .. " callback must be a function") end
    end
    result.print = options.print or hostPrint
    result.warn = options.warn or hostWarn or hostPrint
    return result
end
local KEYWORDS = {}
for word in string.gmatch("and break continue do else elseif end false for function if in local nil not or repeat return then true until while", "%S+") do KEYWORDS[word] = true end
local function lex(source, config)
    local tokens, index, line = {}, 1, 1
    local function advance(text)
        local _, count = string.gsub(text, "\n", "")
        line += count
        index += #text
    end
    local function push(kind, value, at)
        if #tokens >= config.maxTokens then fail("Token budget exceeded", at) end
        table.insert(tokens, { kind = kind, value = value, line = at })
    end
    local function longText()
        local opening = string.match(string.sub(source, index), "^%[(=*)%[")
        if opening == nil then return nil end
        local width = #opening + 2
        local ending = "]" .. opening .. "]"
        local finish = string.find(source, ending, index + width, true)
        if not finish then fail("Unterminated long string or comment", line) end
        local value = string.sub(source, index + width, finish - 1)
        if string.sub(value, 1, 2) == "\r\n" then value = string.sub(value, 3)
        elseif string.sub(value, 1, 1) == "\n" then value = string.sub(value, 2) end
        advance(string.sub(source, index, finish + #ending - 1))
        return value
    end
    while index <= #source do
        local c, at = string.sub(source, index, index), line
        if string.match(c, "%s") then advance(c)
        elseif string.sub(source, index, index + 1) == "--" then
            advance("--")
            if string.match(string.sub(source, index), "^%[=*%[") then longText()
            else advance(string.match(string.sub(source, index), "^[^\n]*")) end
        elseif string.match(string.sub(source, index), "^%[=*%[") then push("string", longText(), at)
        elseif c == '"' or c == "'" then
            local quote, parts, closed = c, {}, false
            advance(c)
            while index <= #source do
                c = string.sub(source, index, index)
                if c == quote then advance(c) closed = true break end
                if c == "\n" or c == "\r" then fail("Unterminated quoted string", at) end
                if c ~= "\\" then table.insert(parts, c) advance(c)
                else
                    advance(c)
                    local escaped = string.sub(source, index, index)
                    local escapes = { n = "\n", r = "\r", t = "\t", a = "\a", b = "\b", f = "\f", v = "\v", ["\\"] = "\\", ['"'] = '"', ["'"] = "'" }
                    if escaped == "z" then
                        advance(escaped)
                        while index <= #source and string.match(string.sub(source,index,index), "%s") do advance(string.sub(source,index,index)) end
                    elseif escapes[escaped] then table.insert(parts, escapes[escaped]) advance(escaped)
                    elseif escaped == "\n" then table.insert(parts, "\n") advance(escaped)
                    elseif escaped == "x" then
                        local text = string.match(string.sub(source, index), "^x[%da-fA-F][%da-fA-F]")
                        if not text then fail("Invalid hexadecimal escape", at) end
                        table.insert(parts, string.char(tonumber(string.sub(text, 2), 16))) advance(text)
                    elseif string.match(escaped, "%d") then
                        local text = string.match(string.sub(source, index), "^%d%d?%d?")
                        local number = tonumber(text)
                        if number > 255 then fail("Decimal escape is out of range", at) end
                        table.insert(parts, string.char(number)) advance(text)
                    else fail("Invalid string escape", at) end
                end
            end
            if not closed then fail("Unterminated quoted string", at) end
            push("string", table.concat(parts), at)
        elseif string.match(c, "%d") or c == "." and string.match(string.sub(source,index+1,index+1), "%d") then
            local text = string.match(string.sub(source,index), "^0[xX][%da-fA-F]+")
            if not text then
                local stop = index
                while stop <= #source and string.match(string.sub(source,stop,stop), "%d") do stop += 1 end
                if string.sub(source,stop,stop) == "." and string.sub(source,stop+1,stop+1) ~= "." then
                    stop += 1
                    while stop <= #source and string.match(string.sub(source,stop,stop), "%d") do stop += 1 end
                end
                if string.match(string.sub(source,stop,stop), "[eE]") then
                    stop += 1
                    if string.match(string.sub(source,stop,stop), "[+-]") then stop += 1 end
                    local begin = stop
                    while stop <= #source and string.match(string.sub(source,stop,stop), "%d") do stop += 1 end
                    if begin == stop then fail("Invalid numeric exponent", at) end
                end
                text = string.sub(source,index,stop-1)
            end
            local value = tonumber(text)
            if value == nil then fail("Invalid number", at) end
            push("number", value, at) advance(text)
        elseif string.match(c, "[_%a]") then
            local text = string.match(string.sub(source,index), "^[_%a][_%w]*")
            push(KEYWORDS[text] and "keyword" or "name", text, at) advance(text)
        else
            local operator
            for _, candidate in ipairs({ "..=", "//=", "+=", "-=", "*=", "/=", "%=", "^=", "==", "~=", "<=", ">=", "//", ".." }) do
                if string.sub(source,index,index+#candidate-1) == candidate then operator = candidate break end
            end
            if not operator and string.find("+-*/%^=<>(),;{}[].#", c, 1, true) then operator = c end
            if not operator then fail("Unsupported character '" .. c .. "'", at) end
            push("symbol", operator, at) advance(operator)
        end
    end
    table.insert(tokens, { kind = "eof", value = "<eof>", line = line })
    return tokens
end

local PRECEDENCE = { ["or"] = 1, ["and"] = 2, ["=="] = 3, ["~="] = 3, ["<"] = 3, [">"] = 3, ["<="] = 3, [">="] = 3, [".."] = 4, ["+"] = 5, ["-"] = 5, ["*"] = 6, ["/"] = 6, ["//"] = 6, ["%"] = 6, ["^"] = 8 }
local ASSIGNMENTS = { ["="] = true, ["+="] = true, ["-="] = true, ["*="] = true, ["/="] = true, ["//="] = true, ["%="] = true, ["^="] = true, ["..="] = true }
local Parser = {}
Parser.__index = Parser
function Parser:peek(offset) return self.tokens[self.index + (offset or 0)] or self.tokens[#self.tokens] end
function Parser:pop() local token = self:peek() self.index += 1 return token end
function Parser:accept(value) if self:peek().value == value then return self:pop() end end
function Parser:expect(value)
    local token = self:pop()
    if token.value ~= value then fail("Expected '" .. value .. "', found '" .. tostring(token.value) .. "'", token.line) end
    return token
end
function Parser:name()
    local token = self:pop()
    if token.kind ~= "name" then fail("Expected a variable name", token.line) end
    return token
end
function Parser:block(stops)
    self.blockDepth += 1
    if self.blockDepth > self.config.maxParseDepth then fail("Block nesting budget exceeded", self:peek().line) end
    local statements = {}
    while not stops[self:peek().value] do
        if self:peek().kind == "eof" then fail("Expected end of block", self:peek().line) end
        if not self:accept(";") then
            local statement = self:statement()
            table.insert(statements, statement)
            self:accept(";")
            if statement.kind == "return" and not stops[self:peek().value] then fail("Return must end its block", self:peek().line) end
        end
    end
    self.blockDepth -= 1
    return statements
end
function Parser:functionBody(line)
    self:expect("(")
    local parameters = {}
    if not self:accept(")") then
        repeat table.insert(parameters,self:name().value) until not self:accept(",")
        self:expect(")")
    end
    local previous = self.loopDepth
    self.loopDepth = 0
    local body = self:block({ ["end"] = true })
    self:expect("end") self.loopDepth = previous
    return { kind = "function", parameters = parameters, body = body, line = line }
end
function Parser:expressionList()
    local values = { self:expression() }
    while self:accept(",") do table.insert(values,self:expression()) end
    return values
end
function Parser:expression(minimum)
    minimum = minimum or 0
    self.depth += 1
    if self.depth > self.config.maxParseDepth then fail("Expression nesting budget exceeded", self:peek().line) end
    local token, node = self:pop(), nil
    if token.kind == "number" or token.kind == "string" then node = {kind="literal",value=token.value,line=token.line}
    elseif token.value == "nil" then node = {kind="literal",line=token.line}
    elseif token.value == "true" or token.value == "false" then node = {kind="literal",value=token.value=="true",line=token.line}
    elseif token.kind == "name" then node = {kind="name",name=token.value,line=token.line}
    elseif token.value == "not" or token.value == "-" or token.value == "#" then node = {kind="unary",operator=token.value,value=self:expression(7),line=token.line}
    elseif token.value == "(" then node = {kind="parenthesized",value=self:expression(),line=token.line} self:expect(")")
    elseif token.value == "function" then node = self:functionBody(token.line)
    elseif token.value == "{" then
        local fields, arrayIndex = {}, 1
        while not self:accept("}") do
            local key, value, arrayField
            if self:accept("[") then key=self:expression() self:expect("]") self:expect("=") value=self:expression()
            elseif self:peek().kind=="name" and self:peek(1).value=="=" then
                key={kind="literal",value=self:pop().value,line=token.line} self:pop() value=self:expression()
            else key={kind="literal",value=arrayIndex,line=token.line} arrayIndex+=1 value=self:expression() arrayField=true end
            table.insert(fields,{key=key,value=value,arrayField=arrayField})
            if self:accept("}") then break end
            if not self:accept(",") and not self:accept(";") then fail("Expected a table separator",self:peek().line) end
        end
        node={kind="table",fields=fields,line=token.line}
    else fail("Expected an expression, found '" .. tostring(token.value) .. "'",token.line) end
    while true do
        local next = self:peek()
        if next.value == "(" then
            self:pop()
            local args = {}
            if not self:accept(")") then args=self:expressionList() self:expect(")") end
            node={kind="call",callee=node,args=args,line=next.line}
        elseif next.value == "." then
            self:pop()
            local name=self:name()
            node={kind="index",object=node,key={kind="literal",value=name.value,line=name.line},line=next.line}
        elseif next.value == "[" then
            self:pop() local key=self:expression() self:expect("]")
            node={kind="index",object=node,key=key,line=next.line}
        else
            local precedence = PRECEDENCE[next.value]
            if not precedence or precedence < minimum then break end
            self:pop()
            node={kind="binary",operator=next.value,left=node,right=self:expression(precedence + ((next.value=="^" or next.value=="..") and 0 or 1)),line=next.line}
        end
    end
    self.depth -= 1
    return node
end
function Parser:statement()
    local token,line=self:peek(),self:peek().line
    if self:accept("local") then
        if self:accept("function") then local name=self:name().value return {kind="local",names={name},values={self:functionBody(line)},recursive=true,line=line} end
        local names={self:name().value}
        while self:accept(",") do table.insert(names,self:name().value) end
        return {kind="local",names=names,values=self:accept("=") and self:expressionList() or {},line=line}
    elseif self:accept("function") then
        local target={kind="name",name=self:name().value,line=line}
        while self:accept(".") do target={kind="index",object=target,key={kind="literal",value=self:name().value,line=line},line=line} end
        return {kind="assign",targets={target},operator="=",values={self:functionBody(line)},line=line}
    elseif self:accept("if") then
        local branches={}
        repeat
            local condition=self:expression() self:expect("then")
            table.insert(branches,{condition=condition,body=self:block({["elseif"]=true,["else"]=true,["end"]=true})})
        until not self:accept("elseif")
        local otherwise=self:accept("else") and self:block({["end"]=true}) or {}
        self:expect("end") return {kind="if",branches=branches,otherwise=otherwise,line=line}
    elseif self:accept("for") then
        local name=self:name().value
        self:expect("=") local start=self:expression() self:expect(",") local finish=self:expression()
        local step=self:accept(",") and self:expression() or {kind="literal",value=1,line=line}
        self:expect("do") self.loopDepth+=1 local body=self:block({["end"]=true}) self.loopDepth-=1 self:expect("end")
        return {kind="for",name=name,start=start,finish=finish,step=step,body=body,line=line}
    elseif self:accept("while") then
        local condition=self:expression() self:expect("do") self.loopDepth+=1 local body=self:block({["end"]=true}) self.loopDepth-=1 self:expect("end")
        return {kind="while",condition=condition,body=body,line=line}
    elseif self:accept("repeat") then
        self.loopDepth+=1 local body=self:block({["until"]=true}) self.loopDepth-=1 self:expect("until")
        return {kind="repeat",body=body,condition=self:expression(),line=line}
    elseif self:accept("do") then local body=self:block({["end"]=true}) self:expect("end") return {kind="do",body=body,line=line}
    elseif self:accept("return") then
        local stops={ ["end"]=true,["else"]=true,["elseif"]=true,["until"]=true,[";"]=true,["<eof>"]=true }
        return {kind="return",values=stops[self:peek().value] and {} or self:expressionList(),line=line}
    elseif token.value == "break" or token.value == "continue" then
        self:pop()
        if self.loopDepth==0 then fail(token.value .. " is only valid inside a loop",line) end
        return {kind=token.value,line=line}
    end
    local first=self:expression()
    if self:peek().value=="," or ASSIGNMENTS[self:peek().value] then
        local targets={first}
        while self:accept(",") do table.insert(targets,self:expression()) end
        local operator=self:pop()
        if not ASSIGNMENTS[operator.value] then fail("Expected an assignment",operator.line) end
        if operator.value~="=" and #targets~=1 then fail("Compound assignment requires one target",line) end
        for _,target in ipairs(targets) do if target.kind~="name" and target.kind~="index" then fail("Invalid assignment target",line) end end
        return {kind="assign",targets=targets,values=self:expressionList(),operator=operator.value,line=line}
    end
    if first.kind~="call" then fail("Expected an assignment or function call",line) end
    return {kind="call-statement",call=first,line=line}
end

local function environment(parent) return {parent=parent,values={},declared={}} end
local function declare(env,name,value) env.declared[name]=true env.values[name]=value end
local function lookup(env,name,line)
    local scope=env
    while scope do if scope.declared[name] then return scope.values[name] end scope=scope.parent end
    fail("Global '" .. name .. "' is not available in this isolated runtime",line)
end
local function binding(env,name)
    local scope=env
    while scope do if scope.declared[name] then return scope end if not scope.parent then return scope end scope=scope.parent end
end
local function tick(ctx,line)
    ctx.steps+=1
    if ctx.steps>ctx.config.maxSteps then fail("Instruction budget exceeded",line) end
end
local function numeric(value,line)
    if type(value)~="number" then fail("Expected a number",line) end
    return value
end
local function stringValue(value,line)
    if type(value)~="string" then fail("Expected a string",line) end
    return value
end
local function finite(value,line)
    numeric(value,line)
    if value~=value or value==math.huge or value==-math.huge then fail("Expected a finite number",line) end
    return value
end
local function makeString(ctx,value,line)
    if #value>ctx.config.maxStringBytes then fail("String size budget exceeded",line) end
    ctx.stringBytes+=#value
    if ctx.stringBytes>ctx.config.maxAllocatedStringBytes then fail("String allocation budget exceeded",line) end
    return value
end
local function dataTable(ctx,line,readonly)
    ctx.tables+=1
    if ctx.tables>ctx.config.maxTables then fail("Table allocation budget exceeded",line) end
    return {kind="table",values={},readonly=readonly}
end
local function tableValue(value,line)
    if type(value)~="table" or value.kind~="table" then fail("Expected a table",line) end
    return value
end
local function tableKey(key,line)
    if key==nil or type(key)=="number" and key~=key then fail("Invalid table key",line) end
    if type(key)~="string" and type(key)~="number" and type(key)~="boolean" then fail("Only string, number or boolean table keys are supported",line) end
    return key
end
local function writeTable(ctx,object,key,value,line)
    tableValue(object,line) tableKey(key,line)
    if object.readonly then fail("Runtime library tables are read-only",line) end
    if object.values[key]==nil and value~=nil then
        ctx.entries+=1
        if ctx.entries>ctx.config.maxTableEntries then fail("Table entry budget exceeded",line) end
    end
    object.values[key]=value
end
local function display(value)
    if type(value)=="table" then return value.kind=="table" and "[table]" or "[function]" end
    return tostring(value)
end
local function length(value,line,ctx)
    if type(value)=="string" then return #value end
    tableValue(value,line)
    local n=0
    while value.values[n+1]~=nil do if ctx then tick(ctx,line) end n+=1 end
    return n
end
local function binary(ctx,operator,left,right,line)
    if operator=="==" then return left==right elseif operator=="~=" then return left~=right end
    if operator==".." then
        if (type(left)~="string" and type(left)~="number") or (type(right)~="string" and type(right)~="number") then fail("Concatenation requires strings or numbers",line) end
        if #tostring(left)+#tostring(right)>ctx.config.maxStringBytes then fail("String size budget exceeded",line) end
        return makeString(ctx,tostring(left)..tostring(right),line)
    end
    if operator=="<" or operator==">" or operator=="<=" or operator==">=" then
        if type(left)~=type(right) or type(left)~="number" and type(left)~="string" then fail("Comparison requires two numbers or two strings",line) end
        if operator=="<" then return left<right elseif operator==">" then return left>right elseif operator=="<=" then return left<=right else return left>=right end
    end
    numeric(left,line) numeric(right,line)
    if operator=="+" then return left+right elseif operator=="-" then return left-right elseif operator=="*" then return left*right elseif operator=="/" then return left/right
    elseif operator=="//" then return math.floor(left/right) elseif operator=="%" then return left%right elseif operator=="^" then return left^right end
    fail("Unsupported operator "..operator,line)
end
local evaluate, execute, evaluateList, invoke
local function one(ctx,node,env) return evaluate(ctx,node,env)[1] end
evaluateList=function(ctx,nodes,env)
    local result={n=0}
    for index,node in ipairs(nodes) do
        local values=evaluate(ctx,node,env)
        local count=index==#nodes and values.n or 1
        for i=1,count do result.n+=1 result[result.n]=values[i] end
    end
    return result
end
invoke=function(ctx,callee,args,line)
    if type(callee)~="table" or callee.kind~="builtin" and callee.kind~="closure" then fail("Attempt to call a non-function",line) end
    ctx.callDepth+=1
    if ctx.callDepth>ctx.config.maxCallDepth then fail("Call depth budget exceeded",line) end
    tick(ctx,line)
    local values
    if callee.kind=="builtin" then values=callee.invoke(args,line)
    else
        local scope=environment(callee.env)
        for index,name in ipairs(callee.node.parameters) do declare(scope,name,args[index]) end
        local control=execute(ctx,callee.node.body,scope)
        values=control and control.kind=="return" and control.values or packed()
    end
    ctx.callDepth-=1
    return values
end
evaluate=function(ctx,node,env)
    tick(ctx,node.line)
    if node.kind=="literal" then return packed(type(node.value)=="string" and makeString(ctx,node.value,node.line) or node.value)
    elseif node.kind=="name" then return packed(lookup(env,node.name,node.line))
    elseif node.kind=="parenthesized" then return packed(one(ctx,node.value,env))
    elseif node.kind=="function" then return packed({kind="closure",node=node,env=env})
    elseif node.kind=="index" then
        local object=tableValue(one(ctx,node.object,env),node.line)
        local key=tableKey(one(ctx,node.key,env),node.line)
        return packed(object.values[key])
    elseif node.kind=="call" then return invoke(ctx,one(ctx,node.callee,env),evaluateList(ctx,node.args,env),node.line)
    elseif node.kind=="unary" then
        local value=one(ctx,node.value,env)
        if node.operator=="not" then return packed(not truth(value)) elseif node.operator=="-" then return packed(-numeric(value,node.line)) else return packed(length(value,node.line,ctx)) end
    elseif node.kind=="binary" then
        local left=one(ctx,node.left,env)
        if node.operator=="and" then if truth(left) then return packed(one(ctx,node.right,env)) else return packed(left) end
        elseif node.operator=="or" then if truth(left) then return packed(left) else return packed(one(ctx,node.right,env)) end end
        return packed(binary(ctx,node.operator,left,one(ctx,node.right,env),node.line))
    elseif node.kind=="table" then
        local object=dataTable(ctx,node.line)
        for index,field in ipairs(node.fields) do
            local key=one(ctx,field.key,env)
            local values=evaluate(ctx,field.value,env)
            local count=field.arrayField and index==#node.fields and values.n or 1
            for n=1,count do writeTable(ctx,object,field.arrayField and key+n-1 or key,values[n],node.line) end
        end
        return packed(object)
    end
    fail("Unsupported expression",node.line)
end
execute=function(ctx,body,env)
    for _,node in ipairs(body) do
        tick(ctx,node.line)
        if node.kind=="local" then
            if node.recursive then env=environment(env) declare(env,node.names[1],nil) end
            local values=evaluateList(ctx,node.values,env)
            if not node.recursive then env=environment(env) end
            for index,name in ipairs(node.names) do declare(env,name,values[index]) end
        elseif node.kind=="assign" then
            local references={}
            for _,target in ipairs(node.targets) do
                if target.kind=="name" then table.insert(references,{scope=binding(env,target.name),name=target.name})
                else table.insert(references,{object=tableValue(one(ctx,target.object,env),target.line),key=tableKey(one(ctx,target.key,env),target.line)}) end
            end
            local values=evaluateList(ctx,node.values,env)
            for index,reference in ipairs(references) do
                local value=values[index]
                if node.operator~="=" then
                    local previous
                    if reference.scope then previous=reference.scope.values[reference.name] else previous=reference.object.values[reference.key] end
                    value=binary(ctx,string.sub(node.operator,1,-2),previous,value,node.line)
                end
                if reference.scope then declare(reference.scope,reference.name,value) else writeTable(ctx,reference.object,reference.key,value,node.line) end
            end
        elseif node.kind=="call-statement" then evaluate(ctx,node.call,env)
        elseif node.kind=="return" then return {kind="return",values=evaluateList(ctx,node.values,env)},env
        elseif node.kind=="break" or node.kind=="continue" then return {kind=node.kind},env
        elseif node.kind=="do" then local control=execute(ctx,node.body,environment(env)) if control then return control,env end
        elseif node.kind=="if" then
            local chosen=node.otherwise
            for _,branch in ipairs(node.branches) do if truth(one(ctx,branch.condition,env)) then chosen=branch.body break end end
            local control=execute(ctx,chosen,environment(env)) if control then return control,env end
        elseif node.kind=="for" then
            local start,finish,step=finite(one(ctx,node.start,env),node.line),finite(one(ctx,node.finish,env),node.line),finite(one(ctx,node.step,env),node.line)
            if step==0 then fail("For-loop step must not be zero",node.line) end
            local index=start
            while step>0 and index<=finish or step<0 and index>=finish do
                tick(ctx,node.line)
                local scope=environment(env) declare(scope,node.name,index)
                local control=execute(ctx,node.body,scope)
                if control and control.kind=="return" then return control,env elseif control and control.kind=="break" then break end
                index+=step
            end
        elseif node.kind=="while" then
            while truth(one(ctx,node.condition,env)) do
                tick(ctx,node.line)
                local control=execute(ctx,node.body,environment(env))
                if control and control.kind=="return" then return control,env elseif control and control.kind=="break" then break end
            end
        elseif node.kind=="repeat" then
            while true do
                tick(ctx,node.line)
                local control,scope=execute(ctx,node.body,environment(env))
                if control and control.kind=="return" then return control,env elseif control and control.kind=="break" then break end
                if truth(one(ctx,node.condition,scope)) then break end
            end
        else fail("Unsupported statement",node.line) end
    end
    return nil,env
end

local function runtime(config)
    local ctx={config=config,steps=0,callDepth=0,tables=0,entries=0,stringBytes=0,outputs=0,outputBytes=0}
    local env=environment()
    local function builtin(name,callback) declare(env,name,{kind="builtin",invoke=callback}) end
    local function library(name,functions)
        local object={kind="table",values={},readonly=true}
        for key,callback in pairs(functions) do object.values[key]={kind="builtin",invoke=callback} end
        declare(env,name,object) return object
    end
    local function count(args,n,line,name)
        if args.n<n then fail(name.." expects at least "..n.." argument(s)",line) end
    end
    local function output(callback,args,line)
        ctx.outputs+=1
        if ctx.outputs>config.maxOutputLines then fail("Output line budget exceeded",line) end
        local parts,total={},0
        for i=1,args.n do
            local text=display(args[i]) total+=#text+1
            if total>config.maxOutputBytes then fail("Output byte budget exceeded",line) end
            table.insert(parts,text)
        end
        local message=table.concat(parts,"\t")
        ctx.outputBytes+=#message
        if ctx.outputBytes>config.maxOutputBytes then fail("Output byte budget exceeded",line) end
        callback(message)
        return packed()
    end
    builtin("print",function(args,line) return output(config.print,args,line) end)
    builtin("warn",function(args,line) return output(config.warn,args,line) end)
    builtin("error",function(args,line) fail(display(args[1]),line) end)
    builtin("assert",function(args,line) if not truth(args[1]) then fail(args[2] and display(args[2]) or "Assertion failed",line) end return args end)
    builtin("tostring",function(args,line) return packed(makeString(ctx,display(args[1]),line)) end)
    builtin("tonumber",function(args,line)
        if args[1]~=nil and type(args[1])~="number" and type(args[1])~="string" then return packed(nil) end
        return packed(tonumber(args[1]))
    end)
    builtin("type",function(args) local value=args[1] if type(value)=="table" then return packed(value.kind=="table" and "table" or "function") end return packed(type(value)) end)
    local maths={}
    for _,name in ipairs({"abs","floor","ceil","sqrt","sin","cos","tan","deg","rad","exp","log"}) do
        maths[name]=function(args,line) count(args,1,line,"math."..name) return packed(math[name](numeric(args[1],line))) end
    end
    for _,name in ipairs({"min","max"}) do
        maths[name]=function(args,line) count(args,1,line,"math."..name) for i=1,args.n do numeric(args[i],line) end return packed(math[name](table.unpack(args,1,args.n))) end
    end
    maths.pow=function(args,line) count(args,2,line,"math.pow") return packed(numeric(args[1],line)^numeric(args[2],line)) end
    maths.log=function(args,line)
        count(args,1,line,"math.log") local value=numeric(args[1],line)
        if args[2]==nil then return packed(math.log(value)) end
        local base=numeric(args[2],line)
        if base<=0 or base==1 then fail("Invalid logarithm base",line) end
        return packed(math.log(value)/math.log(base))
    end
    maths.clamp=function(args,line) count(args,3,line,"math.clamp") local value,low,high=numeric(args[1],line),numeric(args[2],line),numeric(args[3],line) if low>high then fail("math.clamp minimum exceeds maximum",line) end return packed(math.clamp(value,low,high)) end
    local mathTable=library("math",maths) mathTable.values.pi,mathTable.values.huge=math.pi,math.huge
    local strings={}
    for _,name in ipairs({"lower","upper","reverse"}) do
        strings[name]=function(args,line) count(args,1,line,"string."..name) return packed(makeString(ctx,string[name](stringValue(args[1],line)),line)) end
    end
    strings.len=function(args,line) count(args,1,line,"string.len") return packed(#stringValue(args[1],line)) end
    strings.sub=function(args,line) count(args,2,line,"string.sub") return packed(makeString(ctx,string.sub(stringValue(args[1],line),finite(args[2],line),args[3] and finite(args[3],line) or -1),line)) end
    strings.rep=function(args,line)
        count(args,2,line,"string.rep") local value,n=stringValue(args[1],line),finite(args[2],line)
        local separator=args[3] and stringValue(args[3],line) or ""
        n=math.max(0,math.floor(n))
        if n*#value+math.max(0,n-1)*#separator>config.maxStringBytes or n>config.maxStringBytes then fail("String size budget exceeded",line) end
        local repeated=n==0 and "" or string.rep(value..separator,n-1)..value
        return packed(makeString(ctx,repeated,line))
    end
    library("string",strings)
    local tables={}
    tables.insert=function(args,line)
        count(args,2,line,"table.insert") local object=tableValue(args[1],line) if object.readonly then fail("Runtime library tables are read-only",line) end
        local n=length(object,line,ctx)
        local position,value=n+1,args[2]
        if args.n>=3 then position,value=finite(args[2],line),args[3] end
        if position~=math.floor(position) or position<1 or position>n+1 then fail("Invalid table insertion position",line) end
        for i=n,position,-1 do tick(ctx,line) writeTable(ctx,object,i+1,object.values[i],line) end
        writeTable(ctx,object,position,value,line) return packed()
    end
    tables.remove=function(args,line)
        count(args,1,line,"table.remove") local object=tableValue(args[1],line) if object.readonly then fail("Runtime library tables are read-only",line) end
        local n=length(object,line,ctx) local position=args[2] and finite(args[2],line) or n
        if position~=math.floor(position) or position<1 or position>n then return packed(nil) end
        local value=object.values[position]
        for i=position,n-1 do tick(ctx,line) object.values[i]=object.values[i+1] end object.values[n]=nil
        return packed(value)
    end
    tables.concat=function(args,line)
        count(args,1,line,"table.concat") local object=tableValue(args[1],line)
        local separator=args[2] and stringValue(args[2],line) or ""
        local parts,total={},0
        for i=1,length(object,line,ctx) do
            tick(ctx,line)
            local value=object.values[i]
            if type(value)~="string" and type(value)~="number" then fail("table.concat requires string or number entries",line) end
            local text=tostring(value) total+=#text+#separator
            if total>config.maxStringBytes then fail("String size budget exceeded",line) end
            table.insert(parts,text)
        end
        return packed(makeString(ctx,table.concat(parts,separator),line))
    end
    library("table",tables)
    return ctx,env
end
local function export(value,memo)
    if type(value)~="table" then return value end
    if value.kind~="table" then return "[function]" end
    if memo[value] then return memo[value] end
    local result={} memo[value]=result
    for key,item in pairs(value.values) do result[key]=export(item,memo) end
    return result
end
function Sandbox.compile(source,options)
    local ok,body,config=pcall(function()
        local settings=configuration(options)
        if type(source)~="string" then fail("Source must be a string") end
        if #source>settings.maxSourceBytes then fail("Source byte budget exceeded") end
        local parser=setmetatable({tokens=lex(source,settings),index=1,depth=0,blockDepth=0,loopDepth=0,config=settings},Parser)
        local ast=parser:block({["<eof>"]=true}) parser:expect("<eof>")
        return ast,settings
    end)
    if not ok then return nil,tostring(body) end
    return function()
        local ctx,env=runtime(config)
        local control=execute(ctx,body,env)
        local values=control and control.values or packed()
        local memo={}
        for i=1,values.n do values[i]=export(values[i],memo) end
        return table.unpack(values,1,values.n)
    end
end
return Sandbox
end)()

local scriptEntries = {
	{ id = "hello", builtin = true, name = "Hello world", description = "Send your first message to the console.", source = 'print("Hello, world!")', handler = function() print("Hello, world!") end },
	{ id = "executor-tester", builtin = true, name = "Executor Tester", description = "Check the available runtime functions.", source = 'local u="https://robloxscripts.com/raw/executor-tester-v26" local ok,body=pcall(function() local okh,h=pcall(function() return game.HttpGet end) if okh and typeof(h)=="function" then local okg,b=pcall(function() return game:HttpGet(u) end) if okg and type(b)=="string" then return b end end local f=(typeof(request)=="function" and request) or (typeof(http_request)=="function" and http_request) or (typeof(syn)=="table" and typeof(syn.request)=="function" and syn.request) if f then local okr,r=pcall(f,{Url=u,Method="GET"}) if okr and type(r)=="table" then local b=r.Body or r.body if type(b)=="string" then return b end end end error("no working HTTP function") end) if ok and type(body)=="string" then local fn,err=loadstring(body) if fn then fn() else warn("Mitvia Executor Tester: compile failed - "..tostring(err)) end else warn("Mitvia Executor Tester: fetch failed - "..tostring(body)) end', hostRequired = true },
	{ id = "infinite-yield", builtin = true, name = "Infinite yield", description = "Open Infinite Yield.", source = 'local u="https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source" local ok,body=pcall(function() local okh,h=pcall(function() return game.HttpGet end) if okh and typeof(h)=="function" then local okg,b=pcall(function() return game:HttpGet(u) end) if okg and type(b)=="string" then return b end end local f=(typeof(request)=="function" and request) or (typeof(http_request)=="function" and http_request) or (typeof(syn)=="table" and typeof(syn.request)=="function" and syn.request) if f then local okr,r=pcall(f,{Url=u,Method="GET"}) if okr and type(r)=="table" then local b=r.Body or r.body if type(b)=="string" then return b end end end error("no working HTTP function") end) if ok and type(body)=="string" then local fn,err=loadstring(body) if fn then fn() else warn("Mitvia Infinite Yield: compile failed - "..tostring(err)) end else warn("Mitvia Infinite Yield: fetch failed - "..tostring(body)) end', hostRequired = true },
}
local runningScripts = {}
local library = { favorites = {}, recent = {}, view = "saved", pending = false, file = "Mitvia/scripts.json", chips = {}, hidden = {} }
library.sources = { scriptblox = "ScriptBlox", robloxscripts = "RobloxScripts", rscripts = "RScripts", haxhell = "HaxHell" }
library.write = function()
	if library.pending or type(writefile) ~= "function" then return end
	library.pending = true
	task.delay(0.5, function()
		library.pending = false
		pcall(function()
			local saved = {}
			for _, entry in ipairs(scriptEntries) do
				if entry.id:sub(1, 6) == "saved-" then table.insert(saved, { name = entry.name, source = entry.source, hostRequired = entry.hostRequired == true }) end
			end
			local hidden = {}
			for id in pairs(library.hidden) do table.insert(hidden, id) end
			local encoded = HttpService:JSONEncode({ saved = saved, favorites = library.favorites, recent = library.recent, hidden = hidden })
			if #encoded <= 4 * 1024 * 1024 then writefile(library.file, encoded) end
		end)
	end)
end
library.find = function(list, key)
	for index, item in ipairs(list) do
		if item.key == key then return index end
	end
end
library.touch = function(item)
	if #item.source > 262144 then return end
	local index = library.find(library.recent, item.key)
	if index then table.remove(library.recent, index) end
	table.insert(library.recent, 1, item)
	while #library.recent > 20 do table.remove(library.recent) end
	library.write()
	if library.changed then library.changed() end
end
library.toggleFavorite = function(key, build)
	local index = library.find(library.favorites, key)
	if index then
		table.remove(library.favorites, index)
	else
		local item = build()
		if not item then notify(T("Run it once before adding it to favorites")) return end
		if #item.source > 262144 then notify(T("Too large to save"), "error") return end
		table.insert(library.favorites, 1, item)
		while #library.favorites > 100 do table.remove(library.favorites) end
	end
	library.write()
	notify(T(index and "Removed from favorites" or "Added to favorites"), index and "info" or "success")
	if library.changed then library.changed() end
end
library.star = function(key, build)
	local function look(button)
		local on = library.find(library.favorites, key) ~= nil
		button.Text, button.TextColor3 = on and "★" or "☆", on and Color3.fromRGB(224, 185, 118) or C.muted
	end
	return { look = look, tap = function(button) library.toggleFavorite(key, build) look(button) end }
end
local function isRemoteHandler(id)
	return type(id) == "string" and (id:match("^scriptblox:") or id:match("^robloxscripts:") or id:match("^rscripts:") or id:match("^haxhell:")) ~= nil
end
local function afterRun()
	if not prefs.notifications then showPage("workspace") end
end
executeSource = function(source, origin, preferredHandler, hostRequired)
	if destroyed or not screen.Parent then return false end
	if type(source) ~= "string" or source:match("^%s*$") then showStatus(T("Nothing to execute")) return false end
	local validSource, sourceLength = pcall(utf8.len, source)
	if #source > 6 * 1024 * 1024 or not validSource or sourceLength == nil then showStatus(T("Execution rejected: source is oversized or not valid UTF-8.")) return false end
	if isRemoteHandler(preferredHandler) then hostRequired = true end
	local executable, knownEntry
	for _, entry in ipairs(scriptEntries) do
		if entry.source == source then knownEntry = entry end
		if entry.source == source and entry.hostRequired then hostRequired = true end
		if entry.source == source and type(entry.handler) == "function" and (not preferredHandler or entry.id == preferredHandler) then executable = entry break end
	end
	local name = executable and executable.name or knownEntry and knownEntry.name or (origin == "editor" and activeTab() and activeTab().name) or tostring(origin or "Script")
	if (executable or knownEntry) and (executable or knownEntry).builtin then name = T(name) end
	local key = executable and executable.id or knownEntry and knownEntry.id or preferredHandler or ("local:" .. tostring(origin) .. ":" .. tostring(activeTabId))
	if runningScripts[key] then showStatus(T("Script is already running")) notify(T("%s is already running", name)) return false end
	local runnable
	if executable then
		runnable = executable.handler
	else
		submitted:Fire(source, { language = "Luau", bytes = #source, submittedAt = os.clock(), origin = origin, tabId = activeTabId, tabName = activeTab() and activeTab().name, runMode = "native" })
		local ok, errorMessage = pcall(mitvia.schedule_script, source)
		if not ok then
			appendLog(name .. ": " .. displayText(errorMessage), Enum.MessageType.MessageError)
			showStatus(T("Execution failed · see Roblox Console"), MESSAGE_STYLES[Enum.MessageType.MessageError].color)
			return false
		end
		appendLog("Queued " .. name, Enum.MessageType.MessageInfo)
		showStatus(T("Running"), C.success)
		return true
	end
	runningScripts[key] = true
	appendLog(T("Running %s", name), Enum.MessageType.MessageInfo)
	showStatus(T("Running"), C.success)
	task.spawn(function()
		local ok, result = pcall(runnable)
		runningScripts[key] = nil
		if destroyed or not screen.Parent then return end
		if ok then
			appendLog(T("Executed %s", name) .. (result ~= nil and (" · " .. displayText(result)) or ""), Enum.MessageType.MessageInfo)
			showStatus(T("Executed"), C.success) notify(T("%s executed", name), "success")
		else
			appendLog(name .. ": " .. displayText(result), Enum.MessageType.MessageError)
			showStatus(T("Execution failed · see Roblox Console"), MESSAGE_STYLES[Enum.MessageType.MessageError].color) notify(T("%s failed · see Console", name), "error")
		end
	end)
	return true
end
local function runHomeQuickScript(id)
	for _, entry in ipairs(scriptEntries) do
		if entry.id == id then
			executeSource(entry.source, "Home quick script: " .. entry.name, entry.id)
			afterRun()
			return
		end
	end
end
for index, entry in ipairs(scriptEntries) do
	if index > 3 then break end
	local quick = actionButton(pages.home, "Quick" .. entry.id, entry.name, 16 + (index - 1) * 131, 124, "play", 112, 30, 11)
	connect(quick.Activated, function() runHomeQuickScript(entry.id) end)
end
connect(executeButton.Activated, function() local tab = activeTab() if not tab then return end saveActiveTab() executeSource(getActiveSource(), "editor", tab.handlerId) end)
localize(label(pages.scripts, "Scripts", UDim2.fromOffset(16, 9), UDim2.fromOffset(120, 20), { TextSize = 14, TextColor3 = C.active, Font = Enum.Font.GothamBold }), "Scripts", 110)
local function chip(parent, name, text, x, width, y, height)
	local button = make("TextButton", { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), BackgroundColor3 = C.button, Text = text, TextColor3 = C.muted, TextSize = 10, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, parent)
	round(button, 4)
	stroke(button, 0.87)
	return button
end
local function setChip(button, on)
	TweenService:Create(button, motion(0.18), { BackgroundColor3 = on and C.tabActive or C.button, TextColor3 = on and C.active or C.muted }):Play()
	button:SetAttribute("Selected", on)
end
local function scriptCard(list, bucket, index, name, title, detail, onOpen, onRun, extra)
	local home = UDim2.fromOffset(0, (index - 1) * 40)
	local card = make("Frame", { Name = name, Position = home, Size = UDim2.new(1, -8, 0, 35), BackgroundColor3 = C.button }, list)
	round(card, 4)
	stroke(card, 0.87)
	local reserve = extra and -183 or -157
	label(card, title, UDim2.fromOffset(9, 3), UDim2.new(1, reserve, 0, 16), { Name = "Title", TextSize = 11, TextColor3 = C.active, TextTruncate = Enum.TextTruncate.AtEnd })
	label(card, detail, UDim2.fromOffset(9, 18), UDim2.new(1, reserve, 0, 13), { Name = "Detail", TextSize = 9, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd })
	local mark = #connections
	local open = actionButton(card, "OpenScript", "Edit", 236, 66, "editor", 6, 23, 10, nil, true)
	local run = actionButton(card, "RunScript", "Run", 306, 66, "play", 6, 23, 10, nil, true)
	while #connections > mark do table.insert(bucket, table.remove(connections)) end
	table.insert(bucket, open.Activated:Connect(function() if open.Active then onOpen() end end))
	table.insert(bucket, run.Activated:Connect(function() if run.Active then onRun() end end))
	if prefs.animations and index <= 6 and (anim.cardIntro or 0) > os.clock() then
		card.Position = home + UDim2.fromOffset(0, 14)
		TweenService:Create(card, TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, (index - 1) * 0.045), { Position = home }):Play()
	end
	if extra then
		local button = make("TextButton", { Name = "Extra", Position = UDim2.fromOffset(209, 6), Size = UDim2.fromOffset(23, 23), BackgroundColor3 = C.button, Text = "", TextColor3 = C.muted, TextSize = 13, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, card)
		round(button, 4)
		stroke(button, 0.85)
		extra.look(button)
		table.insert(bucket, button.Activated:Connect(function() extra.tap(button) end))
	end
	return card
end
local localSearchInput = make("TextBox", { Name = "LocalScriptSearch", Position = UDim2.fromOffset(16, 35), Size = UDim2.fromOffset(316, 22), BackgroundColor3 = C.button, Text = "", PlaceholderText = "Search saved scripts", PlaceholderColor3 = C.muted, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Ubuntu, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, pages.scripts)
round(localSearchInput, 4) stroke(localSearchInput, 0.87)
localize(localSearchInput, "Search saved scripts", nil, "PlaceholderText")
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, localSearchInput)
saveSnippet = actionButton(pages.scripts, "SaveSnippet", "Save", 338, 64, "save", 35, 22, 10)
local localSearchText, localSearchChanging = "", false
local localSearchEmpty = localize(label(pages.scripts, "No matching scripts", UDim2.fromOffset(16, 83), UDim2.fromOffset(386, 113), { Name = "LocalScriptEmpty", TextSize = 11, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Center, Visible = false }), "No matching scripts")
local snippetList = make("ScrollingFrame", { Name = "Snippets", Position = UDim2.fromOffset(16, 83), Size = UDim2.fromOffset(386, 113), BackgroundTransparency = 1, ScrollBarThickness = 4, ScrollBarImageColor3 = C.hover, CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y }, pages.scripts)
local snippetConnections = {}
library.viewRow = make("Frame", { Name = "LocalViews", Position = UDim2.fromOffset(16, 61), Size = UDim2.fromOffset(386, 18), BackgroundTransparency = 1 }, pages.scripts)
do
	local x = 0
	for _, view in ipairs({ { "saved", "Saved", 66 }, { "favorites", "Favorites", 86 }, { "recent", "Recent", 72 } }) do
		local button = chip(library.viewRow, "View" .. view[2], "", x, view[3], 0, 18)
		localize(button, view[2], view[3] - 8)
		library.chips[view[1]] = button
		connect(button.Activated, function() library.setView(view[1]) end)
		x += view[3] + 4
	end
end
library.restore = chip(library.viewRow, "RestoreBuiltins", "", 306, 80, 0, 18)
localize(library.restore, "Restore", 72)
connect(library.restore.Activated, function()
	table.clear(library.hidden)
	library.write()
	library.setView(library.view)
end)
local function rebuildSnippets()
	disconnectList(snippetConnections)
	for _, child in ipairs(snippetList:GetChildren()) do child:Destroy() end
	local term = localSearchText:lower():gsub("^%s+", ""):gsub("%s+$", "")
	local shown = 0
	if library.view == "saved" then
		for index, entry in ipairs(scriptEntries) do
			if library.hidden[entry.id] then continue end
			local title, about = entry.builtin and T(entry.name) or entry.name, T(entry.description or "Saved in this session.")
			local searchable = (displayText(title) .. "\n" .. displayText(entry.description and about or "")):lower()
			if term ~= "" and not searchable:find(term, 1, true) then continue end
			shown += 1
			local remove = (entry.builtin or entry.id:sub(1, 6) == "saved-") and {
				look = function(button) button.Text, button.TextColor3 = "×", C.text end,
				tap = function()
					if entry.builtin then
						library.hidden[entry.id] = true
					else
						local at = table.find(scriptEntries, entry)
						if at then table.remove(scriptEntries, at) end
					end
					library.write()
					notify(T("Deleted %s", title))
					library.setView(library.view)
				end,
			} or nil
			local card = scriptCard(snippetList, snippetConnections, shown, "ScriptCard" .. index, title, about, function()
				local existing
				for _, tab in ipairs(tabs) do if tab.handlerId == entry.id and tab.source == entry.source then existing = tab.id break end end
				if existing then switchTab(existing) else if not newTab(title, entry.source, entry.id) then showPage("editor") return end end
				showPage("editor")
				showStatus(T("Opened %s", title))
			end, function()
				executeSource(entry.source, "script card: " .. entry.name, entry.id)
				afterRun()
			end, remove)
			card:SetAttribute("ScriptId", entry.id)
		end
	else
		for index, item in ipairs(library[library.view]) do
			local origin = library.sources[item.key:match("^(%a+):") or ""]
			local about = (origin and origin .. " · " or "") .. (item.detail or "")
			local searchable = (displayText(item.title) .. "\n" .. displayText(about)):lower()
			if term ~= "" and not searchable:find(term, 1, true) then continue end
			shown += 1
			local card = scriptCard(snippetList, snippetConnections, shown, "ScriptCard" .. index, item.title, about, function()
				local existing
				for _, tab in ipairs(tabs) do if tab.handlerId == item.key and tab.source == item.source then existing = tab.id break end end
				if existing then switchTab(existing) else if not newTab(item.title, item.source, item.key) then showPage("editor") return end end
				showPage("editor")
				showStatus(T("Opened %s", item.title))
			end, function()
				executeSource(item.source, item.title, item.key, true)
				library.touch(item)
				afterRun()
			end, library.star(item.key, function() return item end))
			card:SetAttribute("ScriptId", item.key)
		end
	end
	snippetList.CanvasSize = UDim2.fromOffset(0, shown * 40)
	localSearchEmpty.Visible = snippetList.Visible and shown == 0
	localSearchInput:SetAttribute("ResultCount", shown)
end
library.setView = function(view)
	if view ~= library.view then anim.cardIntro = os.clock() + 0.1 end
	library.view = view
	for name, button in pairs(library.chips) do setChip(button, name == view) end
	library.restore.Visible = view == "saved" and next(library.hidden) ~= nil
	rebuildSnippets()
end
library.changed = function() if library.view ~= "saved" then rebuildSnippets() end end
connect(localSearchInput:GetPropertyChangedSignal("Text"), function()
	if localSearchChanging or destroyed then return end
	local query = localSearchInput.Text
	local valid, characters = pcall(utf8.len, query)
	if not valid or not characters or #query > 160 or characters > 80 or query:find("[%z\1-\31\127]") then
		localSearchChanging = true localSearchInput.Text = localSearchText localSearchChanging = false
		showStatus(T("Local search accepts up to 80 characters / 160 UTF-8 bytes."))
		return
	end
	localSearchText = query
	rebuildSnippets()
	snippetList.CanvasPosition = Vector2.zero
end)
local savedCount = 0
pcall(function()
	if type(isfile) ~= "function" or type(readfile) ~= "function" or not isfile(library.file) then return end
	local stored = HttpService:JSONDecode(readfile(library.file))
	if type(stored) ~= "table" then return end
	local function text(value, limit)
		if type(value) ~= "string" or #value == 0 or #value > limit then return nil end
		local ok, count = pcall(utf8.len, value)
		return ok and count ~= nil and value or nil
	end
	for _, item in ipairs(type(stored.saved) == "table" and stored.saved or {}) do
		local name, source = type(item) == "table" and text(item.name, 96), type(item) == "table" and text(item.source, TEXT_BYTE_LIMIT)
		if name and source and savedCount < 200 then
			savedCount += 1
			table.insert(scriptEntries, { id = "saved-" .. savedCount, name = name, source = source, description = "Saved script", hostRequired = item.hostRequired == true })
		end
	end
	for _, id in ipairs(type(stored.hidden) == "table" and stored.hidden or {}) do
		if text(id, 96) then library.hidden[id] = true end
	end
	for _, bucket in ipairs({ "favorites", "recent" }) do
		for _, item in ipairs(type(stored[bucket]) == "table" and stored[bucket] or {}) do
			local ok = type(item) == "table"
			local key, title, source = ok and text(item.key, 160), ok and text(item.title, 192), ok and text(item.source, 262144)
			if key and title and source and isRemoteHandler(key) and #library[bucket] < 100 and not library.find(library[bucket], key) then
				table.insert(library[bucket], { key = key, title = title, detail = text(item.detail, 320) or "", source = source })
			end
		end
	end
end)
library.setView("saved")
local function saveActiveScript()
	local tab = activeTab()
	if not tab then notify(T("Open a script in the editor first")) return end
	saveActiveTab()
	local source = getActiveSource()
	if source:match("^%s*$") then showStatus(T("Nothing to save")) notify(T("Nothing to save")) return end
	local trustedHandler
	local hostRequired = isRemoteHandler(tab.handlerId)
	for _, entry in ipairs(scriptEntries) do
		if entry.source == source and entry.hostRequired then hostRequired = true end
		if entry.source == source and type(entry.handler) == "function" then trustedHandler = entry.handler break end
	end
	local existing
	for _, entry in ipairs(scriptEntries) do
		if entry.name == tab.name and entry.id:sub(1, 6) == "saved-" then existing = entry break end
	end
	if existing then
		existing.source, existing.handler, existing.hostRequired = source, trustedHandler, hostRequired
	else
		savedCount += 1
		table.insert(scriptEntries, { id = "saved-" .. savedCount, name = tab.name, source = source, description = "Saved script", handler = trustedHandler, hostRequired = hostRequired })
	end
	library.write()
	library.setView("saved")
	showStatus(T(existing and "Updated %s" or "Saved %s", tab.name), C.success)
	notify(T(existing and "Updated %s" or "Saved %s", tab.name), "success")
end
connect(saveSnippet.Activated, saveActiveScript)
connect(editorSave.Activated, saveActiveScript)
connect(registerScriptEvent.Event, function(entry)
	if type(entry) ~= "table" or type(entry.id) ~= "string" or type(entry.name) ~= "string" or type(entry.source) ~= "string" or type(entry.handler) ~= "function" then
		appendLog(T("RegisterScript expects { id, name, source, handler = function }."), Enum.MessageType.MessageWarning)
		return
	end
	local copy = { id = entry.id, name = entry.name, source = entry.source, description = type(entry.description) == "string" and entry.description or nil, handler = entry.handler }
	local replaced = false
	for index, existing in ipairs(scriptEntries) do if existing.id == entry.id then scriptEntries[index] = copy replaced = true break end end
	if not replaced then table.insert(scriptEntries, copy) end
	rebuildSnippets()
	appendLog(T("Registered %s", entry.name), Enum.MessageType.MessageInfo)
end)
catalog = (function()
	local RESPONSE_LIMIT, SOURCE_LIMIT = 8 * 1024 * 1024, 6 * 1024 * 1024
	local MAX_CATALOG_PAGES = 1000000
	local pending, loading, generation = false, false, 0
	local active = nil
	local cardConnections, chipConnections = {}, {}
	local fetchPage, activateEntry, render
	local skeletonShown = false
	local pageCache, pageOrder, cardsReady = {}, {}, nil
	local PAGE_CACHE_SECONDS, PAGE_CACHE_SIZE = 180, 16
	local function validUtf8(value)
		if type(value) ~= "string" then return false end
		local ok, count = pcall(utf8.len, value)
		return ok and count ~= nil
	end
	local function plain(value, maxBytes)
		if not validUtf8(value) then return nil end
		value = value:gsub("[%z\1-\31\127]", " ")
		return value:sub(1, utf8ChunkEnd(value, 1, maxBytes))
	end
	local function encode(value)
		return (value:gsub("([^%w%-%._~])", function(character) return string.format("%%%02X", string.byte(character)) end))
	end
	local function sourceValue(value)
		if not validUtf8(value) then error(T("Script source is not valid UTF-8."), 0) end
		if #value > SOURCE_LIMIT then error(T("Script source exceeds the 6 MiB limit."), 0) end
		if value:match("^%s*$") then error(T("This script has no source."), 0) end
		return value
	end
	local function normalizePageCount(value)
		if type(value) == "string" and not value:match("^%d+$") then error(T("API page count is invalid."), 0) end
		local pagesCount = (type(value) == "number" or type(value) == "string") and tonumber(value) or nil
		if not pagesCount or pagesCount ~= pagesCount or pagesCount == math.huge or pagesCount == -math.huge or pagesCount % 1 ~= 0 or pagesCount < 0 then error(T("API page count is invalid."), 0) end
		return math.clamp(pagesCount, 1, MAX_CATALOG_PAGES)
	end
	local function compact(value)
		if type(value) ~= "number" or value ~= value or value < 1000 then return type(value) == "number" and value == value and tostring(math.floor(value)) or "0" end
		if value >= 1e6 then return string.format("%.1fM", value / 1e6) end
		return string.format("%.1fK", value / 1e3)
	end
	local function validId(id)
		return type(id) == "string" and #id > 0 and #id <= 96 and id:match("^[%w_%-]+$") ~= nil
	end
	local function array(value, what)
		if type(value) ~= "table" then error(T("API response has an invalid %s schema.", what), 0) end
		for key in pairs(value) do
			if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then error(T("API %s must be an array.", what), 0) end
		end
		return value
	end
	local function detail(gameName, verified, key, views)
		return function()
			return ((gameName == "Universal" or gameName == "Script hub") and T(gameName) or gameName) .. (verified and " · " .. T("Verified") or "") .. (key and " · " .. T("Key") or "") .. " · " .. T("%s views", compact(views))
		end
	end
	local providers = {
		{
			id = "scriptblox", name = "ScriptBlox", short = "SB", width = 80, logoSize = 14, logoShift = Vector2.new(0.07, -0.085), logoAsset = "scriptblox", hint = "Search ScriptBlox", credit = "Free scripts from scriptblox.com",
			filters = {
				{ key = "sort", options = { { "Latest" }, { "Top views", "views" }, { "Top likes", "likeCount" } } },
				{ key = "verified", label = "Verified" },
				{ key = "keyless", label = "No key" },
				{ key = "universal", label = "Universal" },
				{ key = "unpatched", label = "Unpatched", default = true },
			},
			url = function(state)
				local values = state.values
				local sort = values.sort[2]
				return "https://scriptblox.com" .. (state.query == "" and "/api/script/fetch?page=" or "/api/script/search?q=" .. encode(state.query) .. "&page=") .. tostring(state.page) .. "&max=20&mode=free"
					.. (sort and "&sortBy=" .. sort .. "&order=desc" or "") .. (values.verified and "&verified=1" or "") .. (values.keyless and "&key=0" or "")
					.. (values.universal and "&universal=1" or "") .. (values.unpatched and "&patched=0" or "")
			end,
			parse = function(decoded)
				if type(decoded) ~= "table" or type(decoded.result) ~= "table" then error(T("API response has an invalid result schema."), 0) end
				local clean = {}
				for index, value in ipairs(array(decoded.result.scripts, "scripts")) do
					if index > 20 then break end
					local title = type(value) == "table" and value.scriptType ~= "paid" and validId(value._id) and plain(value.title, 192)
					if title and title:match("%S") then
						local source = value.script
						if type(source) ~= "string" or source == "" then source = nil end
						local gameName = type(value.game) == "table" and plain(value.game.name, 128) or "Universal"
						table.insert(clean, { id = value._id, title = title, source = source, detail = detail(gameName, value.verified == true, value.key == true, value.views) })
					end
				end
				return clean, normalizePageCount(decoded.result.totalPages)
			end,
			raw = function(entry) return "https://scriptblox.com/api/script/raw/" .. encode(entry.id) end,
		},
		{
			id = "robloxscripts", name = "RobloxScripts", short = "RX", width = 100, logoAsset = "robloxscripts", hint = "Search RobloxScripts", credit = "Scripts from robloxscripts.com",
			filters = {
				{ key = "sort", options = { { "Newest" }, { "Trending", "trending" }, { "Top views", "most-viewed" }, { "Top likes", "most-liked" } } },
				{ key = "game", label = "This game" },
				{ key = "verified", label = "Verified" },
				{ key = "keyless", label = "No key" },
			},
			url = function(state)
				local values = state.values
				local sort = values.sort[2]
				return "https://robloxscripts.com/api/v1/scripts?page=" .. tostring(state.page) .. "&limit=20" .. (state.query ~= "" and "&q=" .. encode(state.query) or "")
					.. (sort and "&sort=" .. sort or "") .. (values.game and "&placeId=" .. string.format("%d", game.PlaceId) or "")
					.. (values.verified and "&verified=true" or "") .. (values.keyless and "&access=free" or "")
			end,
			parse = function(decoded, state)
				if type(decoded) ~= "table" or type(decoded.pagination) ~= "table" then error(type(decoded) == "table" and type(decoded.error) == "string" and plain(decoded.error, 160) or T("API response has an invalid result schema."), 0) end
				if state.values.game and not (type(decoded.meta) == "table" and decoded.meta.placeId ~= nil) then return {}, 1 end
				local clean = {}
				for index, value in ipairs(array(decoded.data, "data")) do
					if index > 20 then break end
					local title = type(value) == "table" and value.accessType ~= "paid" and validId(value.id) and plain(value.title, 192)
					if title and title:match("%S") and type(value.script) == "string" and value.script ~= "" then
						local gameName = type(value.game) == "table" and plain(value.game.name, 128)
							or value.isUniversal == true and "Universal"
							or type(value.games) == "table" and plain(value.games[1], 128)
							or value.isHub == true and "Script hub" or "Universal"
						local verified = type(value.author) == "table" and value.author.verified == true
						table.insert(clean, { id = value.id, title = title, source = value.script, detail = detail(gameName, verified, value.key == true, value.views) })
					end
				end
				return clean, math.min(200, normalizePageCount(decoded.pagination.pages))
			end,
		},
		{
			id = "rscripts", name = "RScripts", short = "RS", width = 76, logoAsset = "rscripts", hint = "Search RScripts", credit = "Scripts from rscripts.net",
			filters = {
				{ key = "sort", options = { { "Latest" }, { "Top views", "views" }, { "Top likes", "likes" } } },
				{ key = "verified", label = "Verified" },
				{ key = "keyless", label = "No key" },
				{ key = "mobile", label = "Mobile" },
			},
			url = function(state)
				local values = state.values
				return "https://rscripts.net/api/v2/scripts?page=" .. tostring(state.page) .. "&orderBy=" .. (values.sort[2] or "date") .. "&sort=desc&notPaid=1"
					.. (state.query ~= "" and "&q=" .. encode(state.query) or "") .. (values.verified and "&verifiedOnly=1" or "")
					.. (values.keyless and "&noKeySystem=1" or "") .. (values.mobile and "&mobileOnly=1" or "")
			end,
			parse = function(decoded)
				if type(decoded) ~= "table" or type(decoded.info) ~= "table" then error(type(decoded) == "table" and type(decoded.error) == "string" and plain(decoded.error, 160) or T("API response has an invalid result schema."), 0) end
				local clean = {}
				for index, value in ipairs(array(decoded.scripts, "scripts")) do
					if index > 20 then break end
					local title = type(value) == "table" and value.paid ~= true and validId(value._id) and plain(value.title, 192)
					local rawUrl = type(value) == "table" and type(value.rawScript) == "string" and #value.rawScript <= 300 and value.rawScript:match("^https://rscripts%.net/raw/[%w%._%-]+$")
					if title and title:match("%S") and rawUrl then
						local gameName = type(value.game) == "table" and (plain(value.game.title, 128) or type(value.game.gameLink) == "string" and plain(((value.game.gameLink:match("/games/%d+/([^/?#]+)") or ""):gsub("%-", " ")), 128))
						if not gameName or not gameName:match("%S") then gameName = "Universal" end
						local verified = type(value.user) == "table" and value.user.verified == true
						table.insert(clean, { id = value._id, title = title, rawUrl = rawUrl, detail = detail(gameName, verified, value.keySystem == true, value.views) })
					end
				end
				return clean, normalizePageCount(decoded.info.maxPages)
			end,
			raw = function(entry) return entry.rawUrl end,
		},
		{
			id = "haxhell", name = "HaxHell", short = "HH", width = 72, logoAsset = "haxhell", hint = "Search HaxHell", credit = "Scripts from haxhell.com",
			filters = {
				{ key = "sort", options = { { "Latest" }, { "Updated", "updated" }, { "Top views", "views" } } },
				{ key = "keyless", label = "No key" },
				{ key = "mobile", label = "Mobile" },
				{ key = "universal", label = "Universal" },
				{ key = "unpatched", label = "Unpatched", default = true },
			},
			url = function(state)
				local values = state.values
				local sort = values.sort[2]
				return "https://haxhell.com/api/v1/scripts?page=" .. tostring(state.page) .. "&limit=20&isPaid=false" .. (#state.query >= 2 and "&q=" .. encode(state.query) or "")
					.. (sort and "&sort=" .. sort or "") .. (values.keyless and "&keySystem=false" or "") .. (values.mobile and "&mobileSupported=true" or "")
					.. (values.universal and "&type=universal" or "") .. (values.unpatched and "&patched=false" or "")
			end,
			parse = function(decoded, state)
				if type(decoded) ~= "table" or type(decoded.pagination) ~= "table" then error(type(decoded) == "table" and type(decoded.error) == "string" and plain(decoded.error, 160) or T("API response has an invalid result schema."), 0) end
				local clean = {}
				for index, value in ipairs(array(decoded.data, "data")) do
					if index > 20 then break end
					local flags = type(value) == "table" and type(value.flags) == "table" and value.flags or {}
					local title = type(value) == "table" and flags.isPaid ~= true and validId(value.id) and plain(value.title, 192)
					local rawUrl = title and type(value.links) == "table" and type(value.links.raw) == "string" and #value.links.raw <= 300 and value.links.raw:match("^https://haxhell%.com/api/raw/[%w%._%-]+$")
					if title and title:match("%S") and rawUrl then
						local gameName = type(value.game) == "table" and plain(value.game.name, 128) or "Universal"
						local views = type(value.stats) == "table" and value.stats.views or 0
						table.insert(clean, { id = value.id, title = title, rawUrl = rawUrl, detail = detail(gameName, flags.verified == true, flags.keySystem == true, views) })
					end
				end
				local pagination = decoded.pagination
				if type(pagination.totalPages) == "number" then return clean, normalizePageCount(pagination.totalPages) end
				return clean, state.page + (pagination.hasMore == true and 1 or 0)
			end,
			raw = function(entry) return entry.rawUrl end,
		},
	}
	local function segment(name, text, x, width)
		local button = chip(pages.scripts, name, "", x, width, 8, 22)
		local content = make("Frame", { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, button)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, content)
		label(content, text, UDim2.new(), UDim2.new(), { Name = "Caption", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2, TextSize = 10, TextColor3 = C.muted })
		return button, content
	end
	local function setSegment(button, on)
		setChip(button, on)
		button.Content.Caption.TextColor3 = on and C.active or C.muted
		local device = button.Content:FindFirstChild("Device")
		if device then
			device.Body.UIStroke.Color = on and C.active or C.muted
			device.Body.Speaker.BackgroundColor3 = on and C.active or C.muted
		end
	end
	local function remoteLogo(content, assetName, shift)
        local asset = mitvia.asset(assetName)
        if not asset then return end
        local holder = make("Frame", { Name = "Logo", Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, LayoutOrder = 1 }, content)
        make("ImageLabel", { Name = "Art", Position = UDim2.fromScale(shift and shift.X or 0, shift and shift.Y or 0), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = asset }, holder)
    end
	local segments = {}
	do
		local localButton, localContent = segment("LocalScriptsTab", "Local", 131, 56)
		localize(localContent.Caption, "Local", 34)
		local device = make("Frame", { Name = "Device", Size = UDim2.fromOffset(9, 13), BackgroundTransparency = 1, LayoutOrder = 1 }, localContent)
		local bodyFrame = make("Frame", { Name = "Body", Position = UDim2.fromOffset(1, 1), Size = UDim2.fromOffset(7, 11), BackgroundTransparency = 1 }, device)
		make("UICorner", { CornerRadius = UDim.new(0, 2) }, bodyFrame)
		make("UIStroke", { Color = C.muted, Thickness = 1 }, bodyFrame)
		make("Frame", { Name = "Speaker", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(3, 1), BackgroundColor3 = C.muted }, bodyFrame)
		segments[false] = localButton
		local x = 189
		for _, provider in ipairs(providers) do
			provider.state = { query = "", page = 1, entries = {}, renderedQuery = "", renderedPage = 1, renderedTotal = 1, values = {} }
			for _, filter in ipairs(provider.filters) do
				provider.state.values[filter.key] = filter.options and filter.options[1] or filter.default == true
			end
			local button, content = segment(provider.name .. "Tab", provider.name, x, provider.width)
			remoteLogo(content, provider.logoAsset, provider.logoShift)
			local logoFrame = content:FindFirstChild("Logo")
			if provider.logoSize and logoFrame then logoFrame.Size = UDim2.fromOffset(provider.logoSize, provider.logoSize) end
			segments[provider] = button
			x += provider.width + 2
		end
	end
	anim.layoutSegments = function()
		local signature = active and active.id or "local"
		for _, provider in ipairs(providers) do
			local logo = segments[provider].Content:FindFirstChild("Logo")
			signature ..= (logo and logo.Visible) and "1" or "0"
		end
		if signature == anim.segmentLayout then return end
		anim.segmentLayout = signature
		local x = 373
		for index = #providers, 0, -1 do
			local provider = providers[index]
			local button = segments[provider or false]
			local content = button.Content
			local on = provider == active
			local logo = content:FindFirstChild("Logo")
			local marked = content:FindFirstChild("Device") ~= nil or (logo ~= nil and logo.Visible)
			content.Caption.Visible = on or not marked
			if provider then content.Caption.Text = (on or marked) and provider.name or provider.short or provider.name:sub(1, 2) end
			local width = on and (provider and provider.width or 56) or 26
			x -= width
			TweenService:Create(button, motion(0.2), { Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(width, 22) }):Play()
			x -= 2
		end
	end
	local body = make("Frame", { Name = "Catalog", Position = UDim2.fromOffset(16, 35), Size = UDim2.fromOffset(386, 163), BackgroundTransparency = 1, Visible = false }, pages.scripts)
	local search = make("TextBox", { Name = "CatalogQuery", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(244, 22), BackgroundColor3 = C.button, Text = "", PlaceholderText = T("Search"), PlaceholderColor3 = C.muted, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Ubuntu, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd }, body)
	round(search, 4) stroke(search, 0.87)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, search)
	local searchButton = actionButton(body, "CatalogSearch", "Search", 322, 64, "arrow", 0, 22, 10)
	local filterButton = actionButton(body, "CatalogFilters", "Filters", 250, 68, "settings", 0, 22, 10)
	local filterDot = make("Frame", { Name = "ActiveDot", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = C.active, Visible = false, ZIndex = 9 }, filterButton)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, filterDot)
	local closeFilters
	local list = make("ScrollingFrame", { Name = "CatalogEntries", Position = UDim2.fromOffset(0, 26), Size = UDim2.fromOffset(386, 115), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 4, ScrollBarImageColor3 = C.hover, ScrollingDirection = Enum.ScrollingDirection.Y }, body)
	local message = label(body, "", UDim2.fromOffset(0, 145), UDim2.fromOffset(276, 18), { Name = "CatalogStatus", TextSize = 9, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd })
	local previous = chip(body, "CatalogPrevious", "<", 282, 24, 145, 18)
	local counter = label(body, "1 / 1", UDim2.fromOffset(308, 145), UDim2.fromOffset(52, 18), { Name = "CatalogPage", TextSize = 9, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Center })
	local nextPage = chip(body, "CatalogNext", ">", 362, 24, 145, 18)
	previous.TextSize, nextPage.TextSize = 12, 12
	local function sync()
		if destroyed or not screen.Parent then return end
		local state = active and active.state
		local ready = active ~= nil and not pending
		searchButton.Active = ready searchButton:SetAttribute("Disabled", not ready)
		previous.Active = ready and state.renderedPage > 1 previous:SetAttribute("Disabled", not previous.Active)
		nextPage.Active = ready and state.renderedPage < state.renderedTotal nextPage:SetAttribute("Disabled", not nextPage.Active)
		previous.TextColor3 = previous.Active and C.active or C.lineNumber
		nextPage.TextColor3 = nextPage.Active and C.active or C.lineNumber
		filterButton.Active = ready filterButton:SetAttribute("Disabled", not ready)
		local filtered = false
		if active then
			for _, filter in ipairs(active.filters) do
				local value = state.values[filter.key]
				if filter.options and value ~= filter.options[1] or not filter.options and value ~= (filter.default == true) then filtered = true end
			end
		end
		filterDot.Visible = filtered
		counter.Text = state and (tostring(state.renderedPage) .. " / " .. tostring(state.renderedTotal)) or ""
		for provider, button in pairs(segments) do setSegment(button, (provider or nil) == active) end
		anim.layoutSegments()
		if ready ~= cardsReady then
			cardsReady = ready
			for _, card in ipairs(list:GetChildren()) do
				for _, name in ipairs({ "OpenScript", "RunScript" }) do
					local button = card:FindFirstChild(name)
					if button then button.Active = ready button:SetAttribute("Disabled", not ready) end
				end
			end
		end
	end
	local function status(text, failed)
		if destroyed or not screen.Parent then return end
		message.Text = plain(displayText(text), 512) or T("Request failed.")
		message.TextColor3 = failed and Color3.fromRGB(227, 139, 146) or C.muted
		sync()
	end
	local function cancel()
		generation += 1
		if loading then
			loading = false
			if skeletonShown then render() end
			status(T("Request canceled. Tap Search to retry."), false)
		end
	end
	local function transport(url, stillCurrent)
		local found, get = pcall(function() return game.HttpGet end)
		local getFailed, getFailure = false, nil
		if found and type(get) == "function" then
			local ok, responseBody = pcall(function() return game:HttpGet(url) end)
			if ok then
				if type(responseBody) ~= "string" then error(T("game:HttpGet returned no text body."), 0) end
				if #responseBody > RESPONSE_LIMIT then error(T("HTTP response exceeds the 8 MiB limit."), 0) end
				return responseBody
			end
			getFailed, getFailure = true, responseBody
			if stillCurrent and not stillCurrent() then error(T("Request canceled before the compatibility retry."), 0) end
		end
		local function fail(reason)
			if getFailed then reason = T("game:HttpGet failed: %s", displayText(getFailure)) .. " · " .. reason end
			error(reason, 0)
		end
		local available = type(request) == "function" and request
			or type(http_request) == "function" and http_request
			or type(syn) == "table" and type(syn.request) == "function" and syn.request
			or type(http) == "table" and type(http.request) == "function" and http.request
			or type(fluxus) == "table" and type(fluxus.request) == "function" and fluxus.request
		if available then
			local ok, response = pcall(available, { Url = url, Method = "GET", Headers = { Accept = "application/json", ["User-Agent"] = "Mitvia" } })
			if not ok then fail(T("HTTP request failed: %s", displayText(response))) end
			if type(response) ~= "table" then fail(T("HTTP adapter returned an invalid response.")) end
			local statusCode = tonumber(response.StatusCode or response.Status)
			if statusCode == 429 then fail(T("Rate limited. Wait a moment and try again.")) end
			if not statusCode or statusCode % 1 ~= 0 or statusCode < 200 or statusCode >= 300 or response.Success == false then
				fail(T("HTTP request failed (%s).", tostring(statusCode or response.StatusMessage or T("unknown status"))))
			end
			local responseBody = response.Body or response.body
			if type(responseBody) ~= "string" then fail(T("HTTP response has no text body.")) end
			if #responseBody > RESPONSE_LIMIT then fail(T("HTTP response exceeds the 8 MiB limit.")) end
			return responseBody
		end
		fail(T("This host has no request or game:HttpGet function."))
	end
	local function current(token)
		return token == generation and not destroyed and screen.Parent ~= nil and active ~= nil and isOpen and currentPage == "scripts"
	end
	local function showSkeleton()
		disconnectList(cardConnections)
		for _, card in ipairs(list:GetChildren()) do card:Destroy() end
		skeletonShown = true
		list.CanvasPosition = Vector2.zero
		list.CanvasSize = UDim2.fromOffset(0, 0)
		for index = 1, 3 do
			local card = make("Frame", { Name = "Skeleton" .. index, Position = UDim2.fromOffset(0, (index - 1) * 40), Size = UDim2.new(1, -8, 0, 35), BackgroundColor3 = C.button }, list)
			round(card, 4)
			stroke(card, 0.87)
			for _, bar in ipairs({ { 9, 8, 168 - index * 22, 8 }, { 9, 22, 96, 6 }, { 236, 6, 66, 23 }, { 306, 6, 66, 23 } }) do
				local block = make("Frame", { Position = UDim2.fromOffset(bar[1], bar[2]), Size = UDim2.fromOffset(bar[3], bar[4]), BackgroundColor3 = C.hover, BackgroundTransparency = 0.3 }, card)
				round(block, 3)
				if prefs.animations then
					TweenService:Create(block, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, (index - 1) * 0.12), { BackgroundTransparency = 0.8 }):Play()
				end
			end
		end
	end
	local function runRequest(work, done, skeleton)
		if destroyed or not screen.Parent or not active or not isOpen or currentPage ~= "scripts" then return false end
		if pending then status(T("A request is still finishing. Please wait."), false) return false end
		generation += 1
		local token = generation
		pending, loading = true, true
		status(T("Loading…"), false)
		if skeleton then showSkeleton() end
		task.delay(12, function()
			if current(token) and loading then
				generation += 1
				loading = false
				if skeletonShown then render() end
				status(T("Request timed out. Retry after the current request finishes."), true)
			end
		end)
		task.spawn(function()
			local ok, result = pcall(work, token)
			pending = false
			if not destroyed and screen.Parent then sync() end
			if not current(token) then
				if not destroyed and active and #active.state.entries == 0 and not loading then fetchPage() end
				return
			end
			loading = false
			if not ok then
				if skeletonShown then render() end
				status(displayText(result), true)
				return
			end
			done(result)
			if skeletonShown and not loading then
				local note, color = message.Text, message.TextColor3
				render()
				message.Text, message.TextColor3 = note, color
			end
		end)
		return true
	end
	local function applyEntry(provider, entry, source, shouldExecute)
		entry.source = source
		local id = provider.id .. ":" .. entry.id
		if shouldExecute then
			executeSource(source, provider.name .. ": " .. entry.title, id, true)
			library.touch({ key = id, title = entry.title, detail = entry.detail(), source = source })
			afterRun()
			return
		end
		if #source > TEXT_BYTE_LIMIT then
			status(T("Too large for the editor (%d bytes max). Run still works.", TEXT_BYTE_LIMIT), true)
			return
		end
		local existing
		for _, tab in ipairs(tabs) do if tab.handlerId == id and tab.source == source then existing = tab.id break end end
		if existing then switchTab(existing) else if not newTab(entry.title, source, id) then return end end
		showPage("editor")
		showStatus(T("Opened %s", entry.title))
	end
	activateEntry = function(entry, shouldExecute)
		local provider = active
		if pending or destroyed or not provider or not isOpen or currentPage ~= "scripts" then return false end
		if entry.source then
			local ok, source = pcall(sourceValue, entry.source)
			if not ok then status(source, true) return false end
			applyEntry(provider, entry, source, shouldExecute)
			return true
		end
		if not provider.raw then status(T("This script has no source."), true) return false end
		return runRequest(function(token)
			local response = transport(provider.raw(entry), function() return current(token) end)
			if not current(token) then return nil end
			return sourceValue(response)
		end, function(source) applyEntry(provider, entry, source, shouldExecute) end)
	end
	render = function()
		skeletonShown = false
		anim.cardIntro = os.clock() + 0.1
		disconnectList(cardConnections)
		for _, card in ipairs(list:GetChildren()) do card:Destroy() end
		local entries = active and active.state.entries or {}
		for index, entry in ipairs(entries) do
			local provider = active
			local key = provider.id .. ":" .. entry.id
			local star = library.star(key, function()
				return entry.source and pcall(sourceValue, entry.source) and { key = key, title = entry.title, detail = entry.detail(), source = entry.source } or nil
			end)
			local toggle = star.tap
			star.tap = function(button)
				if entry.source or not provider.raw or library.find(library.favorites, key) then toggle(button) return end
				runRequest(function(token)
					local response = transport(provider.raw(entry), function() return current(token) end)
					if not current(token) then return nil end
					return sourceValue(response)
				end, function(source)
					entry.source = source
					status(T(provider.credit), false)
					toggle(button)
				end)
			end
			local card = scriptCard(list, cardConnections, index, "CatalogCard" .. index, entry.title, entry.detail(), function() activateEntry(entry, false) end, function() activateEntry(entry, true) end, star)
			card:SetAttribute("ScriptId", entry.id)
		end
		list.CanvasSize = UDim2.fromOffset(0, #entries * 40)
		list.CanvasPosition = Vector2.zero
		cardsReady = nil
		sync()
	end
	fetchPage = function(correctiveFetch, fresh)
		local provider = active
		if not provider then return false end
		local state = provider.state
		if type(state.page) ~= "number" or state.page ~= state.page or state.page % 1 ~= 0 or state.page < 1 or state.page > MAX_CATALOG_PAGES then status(T("Requested API page is invalid."), true) return false end
		local url = provider.url(state)
		local function show(result)
			if state.page > result.totalPages then
				state.page = result.totalPages
				if correctiveFetch then status(T("API page count changed again. Tap Search to refresh."), true) else fetchPage(true, fresh) end
				return
			end
			state.entries = result.entries
			state.renderedQuery, state.renderedPage, state.renderedTotal = state.query, state.page, result.totalPages
			render()
			status(#state.entries == 0 and T("No scripts found. Try fewer filters.") or T(provider.credit), false)
		end
		local kept = not fresh and pageCache[url]
		if kept and os.clock() - kept.at < PAGE_CACHE_SECONDS then
			if destroyed or not screen.Parent or not isOpen or currentPage ~= "scripts" then return false end
			generation += 1
			loading = false
			show(kept.result)
			return true
		end
		return runRequest(function(token)
			local response = transport(url, function() return current(token) end)
			if not current(token) then return nil end
			if not validUtf8(response) then error(T("API response is not valid UTF-8."), 0) end
			local entries, totalPages = provider.parse(HttpService:JSONDecode(response), state)
			local result = { entries = entries, totalPages = totalPages }
			if not pageCache[url] then
				table.insert(pageOrder, url)
				if #pageOrder > PAGE_CACHE_SIZE then pageCache[table.remove(pageOrder, 1)] = nil end
			end
			pageCache[url] = { at = os.clock(), result = result }
			return result
		end, show, true)
	end
	local function refetch(fresh)
		active.state.page = 1
		cancel()
		fetchPage(false, fresh)
	end
	local filterOverlay = make("TextButton", { Name = "FilterPicker", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 60 }, window)
	round(filterOverlay, 7)
	local filterSheet = make("CanvasGroup", { Name = "Sheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(338, 196), BackgroundColor3 = C.black, GroupTransparency = 1, Active = true }, filterOverlay)
	round(filterSheet, 6)
	stroke(filterSheet, 0.5)
	local filterScale = make("UIScale", { Scale = 0.9 }, filterSheet)
	local filterDraft, filterOwner, filtersOpen = nil, nil, false
	closeFilters = function(apply)
		if not filtersOpen then return end
		filtersOpen = false
		TweenService:Create(filterOverlay, motion(0.25), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(filterSheet, motion(0.25), { GroupTransparency = 1 }):Play()
		TweenService:Create(filterScale, motion(0.25), { Scale = 0.9 }):Play()
		task.delay(prefs.animations and 0.25 or 0, function()
			if not filtersOpen and not destroyed then filterOverlay.Visible = false end
		end)
		if not apply or destroyed or pending or not active or active ~= filterOwner then return end
		local values, changed = active.state.values, false
		for key, value in pairs(filterDraft) do
			if values[key] ~= value then changed = true end
			values[key] = value
		end
		if changed then refetch() else sync() end
	end
	local function openFilters()
		if destroyed or filtersOpen or pending or not active then return end
		filtersOpen, filterOwner = true, active
		filterDraft = table.clone(active.state.values)
		disconnectList(chipConnections)
		for _, child in ipairs(filterSheet:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		local provider, items = active, {}
		local function paint()
			for _, item in ipairs(items) do
				local on = item.on()
				item.button.BackgroundColor3 = on and C.active or C.button
				item.button.TextColor3 = on and C.black or C.text
				item.button:SetAttribute("Selected", on)
			end
		end
		local function option(name, text, slot, top, on, pick)
			local home = UDim2.fromOffset(14 + (slot - 1) % 2 * 158, top + math.floor((slot - 1) / 2) * 25)
			local button = make("TextButton", { Name = name, Position = home + UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(152, 22), BackgroundColor3 = C.button, Text = "", TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, filterSheet)
			round(button, 4)
			stroke(button, 0.87)
			i18n.apply({ object = button, key = text, width = 140, prop = "Text", size = 11 })
			table.insert(items, { button = button, on = on })
			TweenService:Create(button, TweenInfo.new(prefs.animations and 0.32 or 0, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, prefs.animations and (#items - 1) * 0.03 or 0), { Position = home }):Play()
			table.insert(chipConnections, button.Activated:Connect(function()
				if not filtersOpen then return end
				pick()
				paint()
			end))
		end
		label(filterSheet, T("Filters") .. " · " .. provider.name, UDim2.fromOffset(14, 9), UDim2.fromOffset(310, 20), { TextSize = 14, TextColor3 = C.active, Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd })
		local y, toggles = 31, 0
		for _, filter in ipairs(provider.filters) do
			if filter.options then
				label(filterSheet, T("Sort"), UDim2.fromOffset(14, y), UDim2.fromOffset(310, 12), { TextSize = 9, TextColor3 = C.muted })
				for index, choice in ipairs(filter.options) do
					option("Sort" .. index, choice[1], index, y + 14, function() return filterDraft[filter.key] == choice end, function() filterDraft[filter.key] = choice end)
				end
				y += 17 + math.ceil(#filter.options / 2) * 25
			end
		end
		label(filterSheet, T("Only show"), UDim2.fromOffset(14, y), UDim2.fromOffset(310, 12), { TextSize = 9, TextColor3 = C.muted })
		for _, filter in ipairs(provider.filters) do
			if not filter.options then
				toggles += 1
				option("Filter" .. filter.key, filter.label, toggles, y + 14, function() return filterDraft[filter.key] == true end, function() filterDraft[filter.key] = not filterDraft[filter.key] end)
			end
		end
		paint()
		local mark = #connections
		local resetButton = actionButton(filterSheet, "ResetFilters", "Reset", 14, 96, "clear", 166, 22, 10, nil, true)
		local applyButton = actionButton(filterSheet, "ApplyFilters", "Apply", 228, 96, "arrow", 166, 22, 10, true, true)
		while #connections > mark do table.insert(chipConnections, table.remove(connections)) end
		table.insert(chipConnections, resetButton.Activated:Connect(function()
			if not filtersOpen then return end
			for _, filter in ipairs(provider.filters) do
				filterDraft[filter.key] = filter.options and filter.options[1] or filter.default == true
			end
			paint()
		end))
		table.insert(chipConnections, applyButton.Activated:Connect(function() closeFilters(true) end))
		filterOverlay.Visible = true
		TweenService:Create(filterOverlay, motion(0.25), { BackgroundTransparency = 0.3 }):Play()
		TweenService:Create(filterSheet, motion(0.25), { GroupTransparency = 0 }):Play()
		TweenService:Create(filterScale, motion(0.3), { Scale = 1 }):Play()
	end
	connect(filterButton.Activated, function() if filterButton.Active then openFilters() end end)
	connect(filterOverlay.Activated, function() closeFilters(false) end)
	local function select(provider)
		if active == provider then sync() return end
		cancel()
		closeFilters(false)
		active = provider
		local remote = provider ~= nil
		body.Visible, snippetList.Visible, saveSnippet.Visible, localSearchInput.Visible = remote, not remote, not remote, not remote
		library.viewRow.Visible = not remote
		localSearchEmpty.Visible = not remote and localSearchInput:GetAttribute("ResultCount") == 0
		if remote then
			search.PlaceholderText, search.Text = T(provider.hint), provider.state.query
			message.Text = T(provider.credit)
			render()
			if #provider.state.entries == 0 and not pending then fetchPage() end
		else
			sync()
		end
	end
	for provider, button in pairs(segments) do
		connect(button.Activated, function() select(provider or nil) end)
	end
	local function searchNow()
		if pending or not active then return end
		local text = search.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if not validUtf8(text) or #text > 160 or (utf8.len(text) or 81) > 80 or text:find("[%z\1-\31\127]") then status(T("Search must be valid text up to 80 characters / 160 UTF-8 bytes."), true) return end
		active.state.query = text
		refetch(true)
	end
	local function turn(delta)
		local state = active and active.state
		if not state then return end
		state.query, state.page = state.renderedQuery, state.renderedPage + delta
		search.Text = state.query
		cancel()
		fetchPage()
	end
	connect(searchButton.Activated, searchNow)
	connect(search.FocusLost, function(enter) if enter then searchNow() end end)
	connect(search:GetPropertyChangedSignal("Text"), function() if loading then cancel() end end)
	connect(previous.Activated, function() if previous.Active then turn(-1) end end)
	connect(nextPage.Activated, function() if nextPage.Active then turn(1) end end)
	sync()
	return {
		cancel = function() cancel() closeFilters(false) end,
		cleanup = function() generation += 1 loading = false disconnectList(cardConnections) disconnectList(chipConnections) end,
		relocalize = function()
			if not active then return end
			search.PlaceholderText, message.Text = T(active.hint), T(active.credit)
			render()
		end,
	}
end)()
localize(label(pages.settings, "Settings", UDim2.fromOffset(16, 9), UDim2.fromOffset(386, 20), { TextSize = 14, TextColor3 = C.active, Font = Enum.Font.GothamBold }), "Settings", 386)
do
	local function build_settings_and_account()
	local settingsList = make("ScrollingFrame", { Name = "Rows", Position = UDim2.fromOffset(0, 34), Size = UDim2.fromOffset(418, 168), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, 266), ScrollBarThickness = 4, ScrollBarImageColor3 = C.hover, ScrollingDirection = Enum.ScrollingDirection.Y }, pages.settings)
	local divider = make("Frame", { Name = "GameDivider", Position = UDim2.fromOffset(16, 4 + 5 * 33 + 12 + 1), Size = UDim2.fromOffset(386, 14), BackgroundTransparency = 1 }, settingsList)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, divider)
	localize(label(divider, "Game", UDim2.new(), UDim2.new(), { AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1, TextSize = 9, TextColor3 = C.muted }), "Game")
	make("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, make("Frame", { Name = "Rule", Size = UDim2.fromOffset(0, 1), BackgroundColor3 = C.hover, LayoutOrder = 2 }, divider))
	make("Frame", { Name = "TopDivider", Position = UDim2.fromOffset(16, 73), Size = UDim2.fromOffset(386, 1), BackgroundColor3 = C.hover }, settingsList)
	local function settingRow(index, name, title, width)
		local row = make("Frame", { Name = name, Position = UDim2.fromOffset(16 + ((index - 1) % 2) * 196, 4 + math.floor((index - 1) / 2) * 33 + (index > 4 and 12 or 0) + (index > 10 and 18 or 0)), Size = UDim2.fromOffset(190, 28), BackgroundColor3 = C.button }, settingsList)
		round(row, 4)
		stroke(row, 0.87)
		localize(label(row, title, UDim2.fromOffset(10, 0), UDim2.fromOffset(width or 126, 28), { TextSize = 11 }), title, width or 126)
		return row
	end
	local function switch(row, name, value, changed)
		local button = make("TextButton", { Name = name, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(36, 18), BackgroundColor3 = C.hover, Text = "", AutoButtonColor = false }, row)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, button)
		local knob = make("Frame", { Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = C.muted }, button)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
		local function render(duration)
			local info = motion(duration)
			TweenService:Create(button, info, { BackgroundColor3 = value and C.accent or C.hover }):Play()
			TweenService:Create(knob, info, { Position = UDim2.new(0, value and 21 or 3, 0.5, 0), BackgroundColor3 = value and Color3.new(1, 1, 1) or C.muted }):Play()
			button:SetAttribute("On", value)
		end
		connect(button.Activated, function()
			value = not value
			render(0.18)
			changed(value)
			savePrefs()
		end)
		render(0)
	end
	local function stepper(row, name, readout, step)
		local value = label(row, readout, UDim2.new(1, -70, 0, 0), UDim2.fromOffset(36, 28), { Name = name .. "Value", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center })
		for index, symbol in ipairs({ "−", "+" }) do
			local button = make("TextButton", { Name = name .. (index == 1 and "Down" or "Up"), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, index == 1 and -72 or -8, 0.5, 0), Size = UDim2.fromOffset(24, 20), BackgroundColor3 = C.hover, Text = symbol, TextColor3 = C.text, TextSize = 15, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, row)
			round(button, 4)
			hover(button, C.hover, C.tabActive)
			connect(button.Activated, function()
				value.Text = step(index == 1 and -1 or 1)
				savePrefs()
			end)
		end
	end
	switch(settingRow(5, "Blur", "Background blur"), "BlurToggle", blurEnabled, function(value)
		blurEnabled, prefs.blur = value, value
		applyBlur()
	end)
	switch(settingRow(6, "Animations", "Animations"), "AnimationToggle", prefs.animations, function(value) prefs.animations = value end)
	switch(settingRow(7, "Notifications", "Notifications"), "NotificationToggle", prefs.notifications, function(value)
		prefs.notifications = value
		notify(T("Notifications on"), "success")
	end)
	switch(settingRow(8, "Streamer", "Streamer mode"), "StreamerToggle", prefs.streamer, function(value)
		prefs.streamer = value
		applyStreamer()
	end)
	switch(settingRow(9, "TopBar", "Top bar button"), "TopBarToggle", prefs.topbar, function(value)
		prefs.topbar = value
		placeLauncher()
		if not value then notify(T("Drag the Mitvia button anywhere")) end
	end)
	switch(settingRow(10, "Draggable", "Draggable window"), "DragToggle", prefs.draggable, function(value)
		prefs.draggable = value
		if anim.showGrabber then anim.showGrabber(value and isOpen) else grabber.Visible = value and isOpen end
	end)
	local center = make("TextButton", { Name = "CenterWindow", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(56, 20), BackgroundColor3 = C.hover, Text = "Center", TextColor3 = C.text, TextSize = 10, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, settingRow(4, "Position", "Window position", 108))
	round(center, 4)
	localize(center, "Center", 50)
	hover(center, C.hover, C.tabActive)
	connect(center.Activated, function()
		prefs.offsetX, prefs.offsetY = 0, 0
		TweenService:Create(stage, motion(0.3), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
		savePrefs()
	end)
	stepper(settingRow(3, "EditorFont", "Editor font", 78), "Font", tostring(fontSize), function(delta)
		fontSize = math.clamp(fontSize + delta, 10, 18)
		prefs.fontSize = fontSize
		updateEditor()
		return tostring(fontSize)
	end)
	stepper(settingRow(1, "UISize", "UI Size", 78), "Size", math.floor(prefs.uiScale * 100 + 0.5) .. "%", function(delta)
		prefs.uiScale = math.clamp(math.floor(prefs.uiScale * 10 + 0.5 + delta) / 10, 0.7, 1.3)
		fit()
		return math.floor(prefs.uiScale * 100 + 0.5) .. "%"
	end)
	local languageButton = make("TextButton", { Name = "LanguageSelect", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(84, 20), BackgroundColor3 = C.hover, Text = i18n.names[i18n.language], TextColor3 = C.text, TextSize = 10, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, settingRow(2, "Language", "Language", 80))
	round(languageButton, 4)
	hover(languageButton, C.hover, C.tabActive)
	languageButton:SetAttribute("Language", i18n.language)
	local picker = make("TextButton", { Name = "LanguagePicker", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 60 }, window)
	round(picker, 7)
	local sheet = make("CanvasGroup", { Name = "Sheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(338, 170), BackgroundColor3 = C.black, GroupTransparency = 1, Active = true }, picker)
	round(sheet, 6)
	stroke(sheet, 0.5)
	local sheetScale = make("UIScale", { Scale = 0.9 }, sheet)
	localize(label(sheet, "Language", UDim2.fromOffset(14, 9), UDim2.fromOffset(310, 20), { TextSize = 14, TextColor3 = C.active, Font = Enum.Font.GothamBold }), "Language", 310)
	local englishNames = { en = "English", vi = "Vietnamese", pt = "Portuguese", es = "Spanish", ru = "Russian", pl = "Polish", de = "German", fr = "French" }
	i18n.english, anim.languageButton = englishNames, languageButton
	local options, optionHomes, pickerOpen = {}, {}, false
	local function markOptions()
		for code, option in pairs(options) do
			local on = code == i18n.language
			option.BackgroundColor3 = on and C.active or C.button
			option.TextColor3 = on and C.black or C.text
			option:SetAttribute("Selected", on)
		end
	end
	local function showPicker(open)
		if destroyed or pickerOpen == open then return end
		pickerOpen = open
		if open then
			picker.Visible = true
			markOptions()
		end
		TweenService:Create(picker, motion(0.25), { BackgroundTransparency = open and 0.3 or 1 }):Play()
		TweenService:Create(sheet, motion(0.25), { GroupTransparency = open and 0 or 1 }):Play()
		TweenService:Create(sheetScale, motion(0.35, open and Enum.EasingStyle.Back or Enum.EasingStyle.Quint), { Scale = open and 1 or 0.9 }):Play()
		if open then
			for index, code in ipairs(i18n.order) do
				local option = options[code]
				option.Position = optionHomes[code] + UDim2.fromOffset(0, 12)
				TweenService:Create(option, TweenInfo.new(prefs.animations and 0.32 or 0, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, prefs.animations and (index - 1) * 0.035 or 0), { Position = optionHomes[code] }):Play()
			end
		else
			task.delay(prefs.animations and 0.25 or 0, function()
				if not pickerOpen and not destroyed then picker.Visible = false end
			end)
			if (anim.tourPending or not prefs.tourSeen) and anim.beginTour then
				anim.tourPending = false
				task.delay(prefs.animations and 0.3 or 0, anim.beginTour)
			end
		end
	end
	for index, code in ipairs(i18n.order) do
		optionHomes[code] = UDim2.fromOffset(14 + ((index - 1) % 2) * 158, 38 + math.floor((index - 1) / 2) * 32)
		local caption = code == "en" and englishNames[code] or englishNames[code] .. " (" .. i18n.names[code] .. ")"
		local option = make("TextButton", { Name = "Language_" .. code, Position = optionHomes[code], Size = UDim2.fromOffset(152, 26), BackgroundColor3 = C.button, Text = caption, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, sheet)
		round(option, 4)
		stroke(option, 0.87)
		options[code] = option
		connect(option.Activated, function()
			if not pickerOpen then return end
			prefs.language, prefs.languageChosen = code, true
			languageButton.Text = i18n.names[code]
			languageButton:SetAttribute("Language", code)
			i18n.set(code)
			if code ~= "en" then notify(T("Translations may not be 100% accurate"), "info") end
			markOptions()
			savePrefs()
			task.delay(prefs.animations and 0.18 or 0, function() showPicker(false) end)
		end)
	end
	connect(languageButton.Activated, function() showPicker(true) end)
	connect(picker.Activated, function()
		prefs.languageChosen = true
		savePrefs()
		showPicker(false)
	end)
	i18n.pick = showPicker
	switch(settingRow(11, "AntiAfk", "Anti-AFK"), "AntiAfkToggle", prefs.antiAfk, function(value) prefs.antiAfk = value end)
	connect(player.Idled, function()
		if not prefs.antiAfk then return end
		pcall(function()
			local virtualUser = game:GetService("VirtualUser")
			virtualUser:CaptureController()
			virtualUser:ClickButton2(Vector2.new())
		end)
	end)
	local FPS_CAPS = { 60, 90, 120, 999 }
	if not table.find(FPS_CAPS, prefs.fpsCap) then prefs.fpsCap = 60 end
	local function applyFpsCap(announce)
		if type(setfpscap) ~= "function" then
			if announce then notify(T("FPS cap is not supported by this executor"), "error") end
			return
		end
		pcall(setfpscap, prefs.fpsCap)
	end
	do
		local row = settingRow(12, "FpsCap", "FPS cap", 100)
		local function caption(value) return value >= 999 and "Max" or tostring(value) end
		local button = make("TextButton", { Name = "FpsSelect", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(54, 20), BackgroundColor3 = C.hover, Text = "", AutoButtonColor = false }, row)
		round(button, 4)
		hover(button, C.hover, C.tabActive)
		local value = label(button, caption(prefs.fpsCap), UDim2.fromOffset(8, 0), UDim2.new(1, -24, 1, 0), { Name = "Value", TextSize = 10 })
		local chevron = make("Frame", { Name = "Chevron", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -11, 0.5, 0), Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 1 }, button)
		for _, side in ipairs({ -1, 1 }) do
			make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 1.7, 0.5, 0), Size = UDim2.fromOffset(5, 1), BackgroundColor3 = C.muted, Rotation = side * -42 }, chevron)
		end
		local height = #FPS_CAPS * 17 + 4
		local catcher = make("TextButton", { Name = "FpsMenuCatcher", Size = UDim2.new(1, 0, 0, 600), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 29 }, settingsList)
		local menu = make("Frame", { Name = "FpsMenu", Position = UDim2.fromOffset(row.Position.X.Offset + 190 - 8 - 54, row.Position.Y.Offset + 26), Size = UDim2.fromOffset(54, 0), BackgroundColor3 = C.button, ClipsDescendants = true, Visible = false, ZIndex = 30 }, settingsList)
		round(menu, 4)
		stroke(menu, 0.7)
		local options, open = {}, false
		local restingCanvas = settingsList.CanvasSize
		local function mark()
			for cap, option in pairs(options) do
				local on = cap == prefs.fpsCap
				option.BackgroundTransparency, option.TextColor3 = on and 0 or 1, on and C.active or C.muted
				option:SetAttribute("Selected", on)
			end
		end
		local function show(state)
			if open == state then return end
			open = state
			catcher.Visible = state
			if state then
				menu.Visible = true
				mark()
				local needed = menu.Position.Y.Offset + height + 6
				if needed > restingCanvas.Y.Offset then
					settingsList.CanvasSize = UDim2.fromOffset(0, needed)
					task.defer(function()
						if open and not destroyed then settingsList.CanvasPosition = Vector2.new(0, math.max(0, settingsList.AbsoluteCanvasSize.Y - settingsList.AbsoluteWindowSize.Y)) end
					end)
				end
			end
			TweenService:Create(chevron, motion(0.2), { Rotation = state and 180 or 0 }):Play()
			local tween = TweenService:Create(menu, motion(state and 0.2 or 0.14), { Size = UDim2.fromOffset(54, state and height or 0) })
			tween.Completed:Connect(function()
				if open or destroyed then return end
				menu.Visible = false
				settingsList.CanvasSize = restingCanvas
			end)
			tween:Play()
		end
		for index, cap in ipairs(FPS_CAPS) do
			local option = make("TextButton", { Name = "Fps" .. caption(cap), Position = UDim2.fromOffset(2, 2 + (index - 1) * 17), Size = UDim2.fromOffset(50, 17), BackgroundColor3 = C.tabActive, BackgroundTransparency = 1, Text = caption(cap), TextColor3 = C.muted, TextSize = 10, Font = Enum.Font.Ubuntu, AutoButtonColor = false, ZIndex = 31 }, menu)
			round(option, 3)
			options[cap] = option
			connect(option.Activated, function()
				if not open then return end
				prefs.fpsCap = cap
				value.Text = caption(cap)
				mark()
				applyFpsCap(true)
				savePrefs()
				show(false)
			end)
		end
		connect(button.Activated, function() show(not open) end)
		connect(catcher.Activated, function() show(false) end)
	end
	if prefs.fpsCap ~= 60 then applyFpsCap(false) end
	local serverRow = settingRow(13, "Server", "Server", 66)
	serverRow.Size = UDim2.fromOffset(386, 28)
	local teleporting = false
	local function findServer(smallest)
		local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&excludeFullGames=true&limit=100", game.PlaceId, smallest and "Asc" or "Desc")
		local ok, body = pcall(function() return game:HttpGet(url) end)
		if not ok or type(body) ~= "string" then
			local send = type(request) == "function" and request or type(http_request) == "function" and http_request
			local response = send and send({ Url = url, Method = "GET" })
			body = type(response) == "table" and (response.Body or response.body) or nil
		end
		local decoded = type(body) == "string" and HttpService:JSONDecode(body)
		if type(decoded) ~= "table" or type(decoded.data) ~= "table" then error("list", 0) end
		local open = {}
		for _, server in ipairs(decoded.data) do
			if type(server) == "table" and type(server.id) == "string" and server.id ~= game.JobId and (tonumber(server.playing) or 0) < (tonumber(server.maxPlayers) or math.huge) then
				table.insert(open, server)
			end
		end
		if smallest then table.sort(open, function(a, b) return (tonumber(a.playing) or 0) < (tonumber(b.playing) or 0) end) end
		return smallest and open[1] or open[math.random(1, math.max(1, #open))]
	end
	local function travel(mode)
		if teleporting or destroyed then return end
		teleporting = true
		notify(T(mode == "rejoin" and "Rejoining…" or "Looking for a server…"))
		task.spawn(function()
			local teleport = game:GetService("TeleportService")
			local ok, problem = pcall(function()
				if mode == "rejoin" then
					if #Players:GetPlayers() <= 1 then teleport:Teleport(game.PlaceId, player) else teleport:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end
					return
				end
				local found, server = pcall(findServer, mode == "small")
				if not found then error("list", 0) end
				if not server then error("none", 0) end
				notify(T("Joining server…"), "success")
				teleport:TeleportToPlaceInstance(game.PlaceId, server.id, player)
			end)
			if not ok and not destroyed then
				notify(T(problem == "list" and "Server list unavailable" or problem == "none" and "No other server found" or "Teleport failed"), "error")
			end
			task.delay(ok and 8 or 1, function() teleporting = false end)
		end)
	end
	for index, action in ipairs({ { "small", "JoinSmallServer", "Small server" }, { "hop", "ServerHop", "Server hop" }, { "rejoin", "RejoinServer", "Rejoin" } }) do
		local button = make("TextButton", { Name = action[2], AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8 - (index - 1) * 102, 0.5, 0), Size = UDim2.fromOffset(96, 20), BackgroundColor3 = C.hover, Text = "", TextColor3 = C.text, TextSize = 10, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, serverRow)
		round(button, 4)
		hover(button, C.hover, C.tabActive)
		localize(button, action[3], 88)
		connect(button.Activated, function() travel(action[1]) end)
	end
	local function buildMitviaTools()
		local Workspace = game:GetService("Workspace")
		local tools = { disabled = {}, noclipParts = {} }
		prefs.fly, prefs.noclip = false, false

		local function currentHumanoid()
			local character = player.Character
			return character and character:FindFirstChildOfClass("Humanoid") or nil
		end
		local function currentRoot()
			local character = player.Character
			return character and character:FindFirstChild("HumanoidRootPart") or nil
		end
		local function copyText(text)
			local setter = type(setclipboard) == "function" and setclipboard or type(toclipboard) == "function" and toclipboard or nil
			if not setter then
				notify(T("Clipboard is not supported by this executor"), "error")
				return
			end
			local ok = pcall(setter, text)
			notify(ok and T("Copied") or T("Copy failed"), ok and "success" or "error")
		end

		-- layout helpers: tool rows sit under a divider at the bottom of the Settings list
		local header = make("Frame", { Name = "ToolsDivider", Position = UDim2.fromOffset(16, 266), Size = UDim2.fromOffset(386, 14), BackgroundTransparency = 1 }, settingsList)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, header)
		localize(label(header, "Tools", UDim2.new(), UDim2.new(), { AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1, TextSize = 9, TextColor3 = C.muted }), "Tools")
		make("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, make("Frame", { Name = "Rule", Size = UDim2.fromOffset(0, 1), BackgroundColor3 = C.hover, LayoutOrder = 2 }, header))
		settingsList.CanvasSize = UDim2.fromOffset(0, 566)

		local function toolRow(index, name, title, width)
			local row = settingRow(index, name, title, width)
			row.Position = row.Position + UDim2.fromOffset(0, 20)
			return row
		end
		local function actionRow(index, name, title, caption, callback)
			local row = toolRow(index, name, title, 100)
			local button = make("TextButton", { Name = name .. "Button", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(58, 20), BackgroundColor3 = C.hover, Text = "", TextColor3 = C.text, TextSize = 10, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, row)
			round(button, 4)
			hover(button, C.hover, C.tabActive)
			localize(button, caption, 52)
			connect(button.Activated, callback)
		end

		-- lighting: fullbright and no fog (original values are restored when switched off)
		local function applyLighting()
			if prefs.fullbright then
				if not tools.light then
					tools.light = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
				end
				Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 2, 14, false
				Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178), Color3.fromRGB(178, 178, 178)
			elseif tools.light then
				for property, value in pairs(tools.light) do pcall(function() Lighting[property] = value end) end
				tools.light = nil
			end
			if prefs.noFog then
				if not tools.fog then tools.fog = { FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd } end
				Lighting.FogStart, Lighting.FogEnd = 1e6, 1e6
			elseif tools.fog then
				for property, value in pairs(tools.fog) do pcall(function() Lighting[property] = value end) end
				tools.fog = nil
			end
		end

		-- noclip
		local function noclipStep()
			local character = player.Character
			if not character then return end
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					tools.noclipParts[part] = true
					part.CanCollide = false
				end
			end
		end
		local function noclipRestore()
			for part in pairs(tools.noclipParts) do
				if part.Parent then part.CanCollide = true end
			end
			table.clear(tools.noclipParts)
		end

		-- fly (joystick / WASD moves along the camera, Jump or Space goes up, Shift or Q goes down)
		local function stopFly()
			if tools.flyVelocity then tools.flyVelocity:Destroy() tools.flyVelocity = nil end
			if tools.flyGyro then tools.flyGyro:Destroy() tools.flyGyro = nil end
			local hum = currentHumanoid()
			if hum then hum.PlatformStand = false end
		end
		local function flyStep()
			local rootPart, hum, camera = currentRoot(), currentHumanoid(), Workspace.CurrentCamera
			if not rootPart or not hum or not camera then return end
			if not tools.flyVelocity or tools.flyVelocity.Parent ~= rootPart then
				if tools.flyVelocity then tools.flyVelocity:Destroy() end
				if tools.flyGyro then tools.flyGyro:Destroy() end
				tools.flyVelocity = Instance.new("BodyVelocity")
				tools.flyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
				tools.flyVelocity.Velocity = Vector3.zero
				tools.flyVelocity.Parent = rootPart
				tools.flyGyro = Instance.new("BodyGyro")
				tools.flyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
				tools.flyGyro.P = 9e4
				tools.flyGyro.Parent = rootPart
			end
			hum.PlatformStand = true
			local cf = camera.CFrame
			local look, right = cf.LookVector, cf.RightVector
			local flatLook, flatRight = Vector3.new(look.X, 0, look.Z), Vector3.new(right.X, 0, right.Z)
			flatLook = flatLook.Magnitude > 0.001 and flatLook.Unit or Vector3.zero
			flatRight = flatRight.Magnitude > 0.001 and flatRight.Unit or Vector3.zero
			local move = hum.MoveDirection
			local direction = look * move:Dot(flatLook) + right * move:Dot(flatRight)
			if hum.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.new(0, 1, 0) end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then direction -= Vector3.new(0, 1, 0) end
			if direction.Magnitude > 1 then direction = direction.Unit end
			tools.flyVelocity.Velocity = direction * prefs.flySpeed
			tools.flyGyro.CFrame = cf
		end

		-- walk speed / jump power / field of view are only enforced while they differ from the defaults
		local function statsStep()
			local hum = currentHumanoid()
			if hum then
				if prefs.walkSpeed ~= 16 and hum.WalkSpeed ~= prefs.walkSpeed then hum.WalkSpeed = prefs.walkSpeed end
				if prefs.jumpPower ~= 50 then
					if not hum.UseJumpPower then hum.UseJumpPower = true end
					if hum.JumpPower ~= prefs.jumpPower then hum.JumpPower = prefs.jumpPower end
				end
			end
			local camera = Workspace.CurrentCamera
			if camera and prefs.fov ~= 70 and camera.FieldOfView ~= prefs.fov then camera.FieldOfView = prefs.fov end
		end

		-- FPS booster: lowest quality level, particles, beams, trails and post effects off (restored when switched off)
		local BOOST_CLASSES = { "ParticleEmitter", "Trail", "Beam", "Smoke", "Fire", "Sparkles", "BloomEffect", "SunRaysEffect", "DepthOfFieldEffect" }
		local function boostItem(item)
			for _, className in ipairs(BOOST_CLASSES) do
				if item:IsA(className) then
					local ok, enabled = pcall(function() return item.Enabled end)
					if ok and enabled then
						tools.disabled[item] = true
						pcall(function() item.Enabled = false end)
					end
					return
				end
			end
		end
		local function setBoost(on)
			if on then
				if tools.boosting then return end
				tools.boosting = true
				pcall(function()
					tools.quality = tools.quality or settings().Rendering.QualityLevel
					settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
				end)
				tools.boostConnection = Workspace.DescendantAdded:Connect(function(item)
					if tools.boosting then boostItem(item) end
				end)
				task.spawn(function()
					for _, item in ipairs(Lighting:GetChildren()) do boostItem(item) end
					local count = 0
					for _, item in ipairs(Workspace:GetDescendants()) do
						if not tools.boosting or destroyed then return end
						boostItem(item)
						count += 1
						if count % 400 == 0 then task.wait() end
					end
				end)
			else
				if not tools.boosting then return end
				tools.boosting = false
				if tools.boostConnection then tools.boostConnection:Disconnect() tools.boostConnection = nil end
				for item in pairs(tools.disabled) do
					if item.Parent then pcall(function() item.Enabled = true end) end
				end
				table.clear(tools.disabled)
				if tools.quality then
					pcall(function() settings().Rendering.QualityLevel = tools.quality end)
					tools.quality = nil
				end
			end
		end

		-- rows
		switch(toolRow(15, "Fullbright", "Fullbright"), "FullbrightToggle", prefs.fullbright, function(value)
			prefs.fullbright = value
			applyLighting()
		end)
		switch(toolRow(16, "NoFog", "No fog"), "NoFogToggle", prefs.noFog, function(value)
			prefs.noFog = value
			applyLighting()
		end)
		switch(toolRow(17, "InfiniteJump", "Infinite jump"), "InfiniteJumpToggle", prefs.infJump, function(value) prefs.infJump = value end)
		switch(toolRow(18, "Noclip", "Noclip"), "NoclipToggle", prefs.noclip, function(value)
			prefs.noclip = value
			if not value then noclipRestore() end
		end)
		switch(toolRow(19, "Fly", "Fly"), "FlyToggle", prefs.fly, function(value)
			prefs.fly = value
			if not value then stopFly() end
		end)
		stepper(toolRow(20, "FlySpeed", "Fly speed", 78), "FlySpeed", tostring(prefs.flySpeed), function(delta)
			prefs.flySpeed = math.clamp(prefs.flySpeed + delta * 10, 10, 200)
			return tostring(prefs.flySpeed)
		end)
		stepper(toolRow(21, "WalkSpeed", "Walk speed", 78), "WalkSpeed", tostring(prefs.walkSpeed), function(delta)
			prefs.walkSpeed = math.clamp(prefs.walkSpeed + delta * 8, 8, 200)
			local hum = currentHumanoid()
			if hum then hum.WalkSpeed = prefs.walkSpeed end
			return tostring(prefs.walkSpeed)
		end)
		stepper(toolRow(22, "JumpPower", "Jump power", 78), "JumpPower", tostring(prefs.jumpPower), function(delta)
			prefs.jumpPower = math.clamp(prefs.jumpPower + delta * 10, 10, 300)
			local hum = currentHumanoid()
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = prefs.jumpPower
			end
			return tostring(prefs.jumpPower)
		end)
		stepper(toolRow(23, "FieldOfView", "Field of view", 78), "Fov", tostring(prefs.fov), function(delta)
			prefs.fov = math.clamp(prefs.fov + delta * 5, 40, 120)
			local camera = Workspace.CurrentCamera
			if camera then camera.FieldOfView = prefs.fov end
			return tostring(prefs.fov)
		end)
		switch(toolRow(24, "FpsBooster", "FPS booster"), "FpsBoosterToggle", prefs.boost, function(value)
			prefs.boost = value
			setBoost(value)
		end)
		actionRow(25, "CopyPlaceId", "Place ID", "Copy", function() copyText(tostring(game.PlaceId)) end)
		actionRow(26, "CopyJobId", "Server ID", "Copy", function() copyText(tostring(game.JobId)) end)
		actionRow(27, "CopyJoinCode", "Join code", "Copy", function()
			copyText(string.format('game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s", game.Players.LocalPlayer)', game.PlaceId, game.JobId))
		end)
		actionRow(28, "ResetCharacter", "Reset character", "Reset", function()
			local hum = currentHumanoid()
			if hum then hum.Health = 0 end
		end)

		do
			local row = toolRow(29, "Theme", "Theme", 60)
			local button = make("TextButton", { Name = "ThemeSelect", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(78, 20), BackgroundColor3 = C.hover, Text = C.theme, TextColor3 = C.active, TextSize = 10, Font = Enum.Font.GothamBold, AutoButtonColor = false }, row)
			round(button, 4)
			hover(button, C.hover, C.tabActive)
			connect(button.Activated, function()
				local order = C.themes.order
				local index = table.find(order, prefs.theme) or 1
				prefs.theme = order[index % #order + 1]
				button.Text = prefs.theme
				savePrefs()
				notify(T("Theme saved. Run Mitvia again to apply it."), "success")
			end)
		end
		-- runtime
		connect(UserInputService.JumpRequest, function()
			if not prefs.infJump then return end
			local hum = currentHumanoid()
			if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		end)
		connect(RunService.Stepped, function()
			if destroyed then return end
			if prefs.noclip then noclipStep() end
			if prefs.fly then flyStep() end
			statsStep()
		end)
		task.spawn(function()
			while not destroyed do
				applyLighting()
				task.wait(0.5)
			end
		end)
		if prefs.boost then setBoost(true) end
		pcall(function()
			local env = type(getgenv) == "function" and getgenv() or _G
			if type(env.__mitvia) == "table" then
				table.insert(env.__mitvia, { Destroy = function()
					stopFly()
					noclipRestore()
					setBoost(false)
					prefs.fullbright, prefs.noFog = false, false
					applyLighting()
				end })
			end
		end)
	end
	buildMitviaTools()
	local tourButton = make("TextButton", { Name = "StartTour", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(373, 9), Size = UDim2.fromOffset(92, 20), BackgroundColor3 = C.button, Text = "", TextColor3 = C.text, TextSize = 10, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, pages.settings)
	stroke(tourButton, 0.87)
	round(tourButton, 4)
	hover(tourButton, C.button, C.hover)
	localize(tourButton, "Quick tour", 84)
	connect(tourButton.Activated, function() if anim.startTour then anim.startTour() end end)
end
do
	localize(label(pages.account, "Account", UDim2.fromOffset(16, 9), UDim2.fromOffset(300, 20), { TextSize = 14, TextColor3 = C.active, Font = Enum.Font.GothamBold }), "Account", 300)
	local profile = make("Frame", { Name = "Profile", Position = UDim2.fromOffset(16, 38), Size = UDim2.fromOffset(386, 50), BackgroundColor3 = C.button }, pages.account)
	round(profile, 4)
	stroke(profile, 0.87)
	local avatar = make("ImageLabel", { Name = "Avatar", Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = C.hover, Image = "" }, profile)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, avatar)
	local portrait = nil
	task.spawn(function()
		local ok, image = pcall(function() return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
		if ok and type(image) == "string" and not destroyed then
			portrait = image
			if anim.refreshAccount then anim.refreshAccount() end
		end
	end)
	local displayName = label(profile, "", UDim2.fromOffset(54, 8), UDim2.fromOffset(320, 18), { Name = "DisplayName", TextSize = 13, TextColor3 = C.active, TextTruncate = Enum.TextTruncate.AtEnd })
	local userName = label(profile, "", UDim2.fromOffset(54, 26), UDim2.fromOffset(320, 14), { Name = "UserName", TextSize = 10, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd })
	local keyCard = make("Frame", { Name = "Key", Position = UDim2.fromOffset(16, 94), Size = UDim2.fromOffset(386, 50), BackgroundColor3 = C.button }, pages.account)
	round(keyCard, 4)
	stroke(keyCard, 0.87)
	local values = {}
	for index, field in ipairs({ { "Status", "Key status" }, { "Expires", "Expires" }, { "Left", "Time left" } }) do
		local x = 12 + (index - 1) * 126
		localize(label(keyCard, field[2], UDim2.fromOffset(x, 8), UDim2.fromOffset(116, 12), { TextSize = 9, TextColor3 = C.muted }), field[2], 116)
		values[field[1]] = label(keyCard, "", UDim2.fromOffset(x, 23), UDim2.fromOffset(116, 18), { Name = field[1], TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd })
	end
	anim.refreshAccount = function()
		if destroyed then return end
		local hidden = prefs.streamer
		displayName.Text = hidden and T("Hidden") or displayText(player.DisplayName)
		userName.Text = hidden and "" or "@" .. player.Name
		avatar.Image = not hidden and portrait or ""
		local expiry, now = anim.keyExpiry, os.time()
		local warning = Color3.fromRGB(227, 139, 146)
		if not KEY_SYSTEM.enabled then
			values.Status.Text, values.Status.TextColor3 = T("No key required"), C.text
			values.Expires.Text, values.Left.Text = "-", "-"
		elseif not anim.keyActive then
			values.Status.Text, values.Status.TextColor3 = T("No key"), C.muted
			values.Expires.Text, values.Left.Text = "-", "-"
		elseif not expiry then
			values.Status.Text, values.Status.TextColor3 = T("Active"), C.success
			values.Expires.Text, values.Left.Text = T("Never"), "-"
		else
			local left = expiry - now
			values.Status.Text, values.Status.TextColor3 = T(left > 0 and "Active" or "Expired"), left > 0 and C.success or warning
			local ok, date = pcall(os.date, "%Y-%m-%d %H:%M", expiry)
			values.Expires.Text = ok and date or "-"
			values.Left.Text = left <= 0 and T("Expired") or left >= 172800 and T("%d days", math.floor(left / 86400)) or left >= 86400 and T("1 day") or left >= 7200 and T("%d hours", math.floor(left / 3600)) or left >= 3600 and T("1 hour") or T("Less than an hour")
			values.Left.TextColor3 = left < 86400 and warning or C.text
		end
		local homeTime = pages.home.KeyTime
		local shown = KEY_SYSTEM.enabled and anim.keyActive == true
		pages.home.KeyCaption.Visible, homeTime.Visible = shown, shown
		if shown then
			homeTime.Text = expiry and expiry > now and values.Expires.Text .. " · " .. values.Left.Text or expiry and values.Left.Text or values.Expires.Text
			homeTime.TextColor3 = expiry and expiry - now < 86400 and warning or C.text
		end
	end
	connect(screen:GetAttributeChangedSignal("Page"), function()
		if currentPage == "account" or currentPage == "home" then anim.refreshAccount() end
	end)
	anim.refreshAccount()
	end
	build_settings_and_account()
end
applyStreamer = function()
	local hidden = prefs.streamer
	anim.refreshAccount()
	pages.home.Welcome.Text = hidden and T("Welcome back") or T("Welcome back, %s", displayText(player.DisplayName))
	pages.home.Session.Player.Text = hidden and T("Hidden") or "@" .. player.Name
	pages.home.Session.Game.Text = hidden and T("Hidden") or displayText(anim.gameName)
	if not hidden then return end
	for _, entry in ipairs(logEntries) do
		for _, chunk in ipairs(entry.chunks) do chunk.Text = maskIdentity(chunk.Text) end
	end
end
applyStreamer()
local PAGE_ORDER = { home = 1, editor = 2, scripts = 3, workspace = 4, settings = 5, account = 6 }
local navIndicator = make("Frame", { Name = "NavIndicator", Position = UDim2.fromOffset(1, 43), Size = UDim2.fromOffset(2, 16), BackgroundColor3 = C.active, ZIndex = 12 }, rail)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, navIndicator)
for _, entry in ipairs({ { "home", 4 }, { "editor", 37 }, { "scripts", 70 }, { "workspace", 103 }, { "settings", 136 }, { "account", 169 } }) do
	local name = entry[1]
	local button = make("TextButton", { Name = name == "settings" and "OpenSettings" or name, Position = UDim2.fromOffset(4, entry[2]), Size = UDim2.fromOffset(42, 29), BackgroundColor3 = C.hover, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 10 }, rail)
	round(button, 4)
	navButtons[name], navIcons[name] = button, icon(button, name == "account" and "profile" or name, C.muted, 18)
	connect(button.Activated, function() showPage(name) end)
	connect(button.MouseEnter, function() TweenService:Create(button, motion(0.12), { BackgroundTransparency = currentPage == name and 0 or 0.45 }):Play() end)
	connect(button.MouseLeave, function() TweenService:Create(button, motion(0.16), { BackgroundTransparency = currentPage == name and 0 or 1 }):Play() end)
end
showPage = function(name, instant)
	if not pages[name] then return end
	if cancelClipboardRequest then cancelClipboardRequest() end
	if catalog then catalog.cancel() end
	saveActiveTab()
	local previous = currentPage
	currentPage = name
	anim.page += 1
	local generation = anim.page
	for _, tween in pairs(anim.tweens) do tween:Cancel() end
	table.clear(anim.tweens)
	local incoming, outgoing = pages[name], pages[previous]
	local slide = not instant and prefs.animations and isOpen and previous ~= name
	for _, page in pairs(pages) do
		if page ~= incoming and not (slide and page == outgoing) then
			page.Visible = false
			page.Position = UDim2.new()
		end
	end
	incoming.Visible = true
	if slide then
		local direction = PAGE_ORDER[name] > PAGE_ORDER[previous] and 1 or -1
		incoming.Position = UDim2.fromScale(direction, 0)
		for page, goal in pairs({ [incoming] = UDim2.new(), [outgoing] = UDim2.fromScale(-direction, 0) }) do
			local tween = TweenService:Create(page, motion(0.4, Enum.EasingStyle.Exponential), { Position = goal })
			anim.tweens[page] = tween
			tween:Play()
		end
		anim.tweens[incoming].Completed:Connect(function()
			if generation ~= anim.page or destroyed then return end
			outgoing.Visible = false
			outgoing.Position = UDim2.new()
		end)
	else
		incoming.Position = UDim2.new()
	end
	for pageName, button in pairs(navButtons) do
		local selected = pageName == name
		button:SetAttribute("Selected", selected)
		TweenService:Create(button, motion(0.2), { BackgroundTransparency = selected and 0 or 1 }):Play()
		tintIcon(navIcons[pageName], selected and C.active or C.muted)
	end
	local chosen = navButtons[name]
	TweenService:Create(navIndicator, motion(0.3), {
		Position = UDim2.fromOffset(1, chosen and chosen.Position.Y.Offset + 6 or navIndicator.Position.Y.Offset),
		BackgroundTransparency = chosen and 0 or 1,
	}):Play()
	if prefs.animations and chosen and previous ~= name then
		navIndicator.Size = UDim2.fromOffset(2, 28)
		TweenService:Create(navIndicator, motion(0.45, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(2, 16) }):Play()
	end
	local focused = UserInputService:GetFocusedTextBox()
	if focused and focused:IsDescendantOf(panel) and not focused:IsDescendantOf(pages[name]) then focused:ReleaseFocus() end
	if name == "workspace" then scrollToOutput() end
	screen:SetAttribute("Page", name)
end
applyBlur = function()
	local shown = isOpen and blurEnabled
	anim.blur += 1
	local generation = anim.blur
	if shown then blur.Enabled = true end
	local tween = TweenService:Create(blur, motion(0.3), { Size = shown and 12 or 0 })
	tween.Completed:Connect(function()
		if generation == anim.blur and not shown and not destroyed then blur.Enabled = false end
	end)
	tween:Play()
end
anim.showGrabber = function(shown)
	local pill = grabber.Pill
	local outline = pill.UIStroke
	anim.grabberTurn = (anim.grabberTurn or 0) + 1
	local turn = anim.grabberTurn
	if shown and not grabber.Visible then
		pill.BackgroundTransparency, outline.Transparency, pill.Size = 1, 1, UDim2.fromOffset(prefs.animations and 30 or 46, 5)
	end
	if shown then grabber.Visible = true end
	local direction = shown and Enum.EasingDirection.Out or Enum.EasingDirection.In
	TweenService:Create(pill, motion(shown and 0.28 or 0.18, Enum.EasingStyle.Quad, direction), { BackgroundTransparency = shown and 0 or 1, Size = UDim2.fromOffset(shown and 46 or 34, 5) }):Play()
	TweenService:Create(outline, motion(shown and 0.28 or 0.18, Enum.EasingStyle.Quad, direction), { Transparency = shown and 0.35 or 1 }):Play()
	if not shown then
		task.delay(prefs.animations and 0.18 or 0, function()
			if turn == anim.grabberTurn and not destroyed then grabber.Visible = false end
		end)
	end
end
local function setOpen(value)
	if anim.keyPending then
		if anim.keyReturn then anim.keyReturn() end
		return
	end
	if cancelClipboardRequest then cancelClipboardRequest() end
	if catalog then catalog.cancel() end
	isOpen = value == true
	launcher.Visible = true
	placeLauncher()
	anim.showGrabber(isOpen and prefs.draggable)
	screen:SetAttribute("Open", isOpen)
	applyBlur()
	if not isOpen then
		local focused = UserInputService:GetFocusedTextBox()
		if focused and focused:IsDescendantOf(screen) then focused:ReleaseFocus() end
	end
	anim.open += 1
	local generation = anim.open
	if not isOpen and not reveal.Visible then return end
	if not anim.revealScale then anim.revealScale = make("UIScale", { Scale = 1 }, reveal) end
	if isOpen and not reveal.Visible then reveal.GroupTransparency, anim.revealScale.Scale = 1, prefs.animations and 0.94 or 1 end
	reveal.Visible = true
	TweenService:Create(anim.revealScale, motion(isOpen and 0.28 or 0.18, Enum.EasingStyle.Quad, isOpen and Enum.EasingDirection.Out or Enum.EasingDirection.In), { Scale = isOpen and 1 or 0.95 }):Play()
	local tween = TweenService:Create(reveal, motion(isOpen and 0.24 or 0.18, Enum.EasingStyle.Quad, isOpen and Enum.EasingDirection.Out or Enum.EasingDirection.In), { GroupTransparency = isOpen and 0 or 1 })
	tween.Completed:Connect(function(state)
		if state ~= Enum.PlaybackState.Completed or generation ~= anim.open or destroyed then return end
		reveal.Visible = isOpen
		if isOpen then syncGutter() end
	end)
	tween:Play()
	if isOpen then task.defer(function() if not destroyed then syncGutter() end end) end
end
connect(setOpenEvent.Event, setOpen)
connect(closeButton.Activated, function() setOpen(false) end)
connect(make("BindableEvent", { Name = "ShowPage" }, screen).Event, function(name) showPage(name) end)
local dragInput, dragStart, launcherStart, dragged = nil, nil, nil, false
local launcherPositioned = false
local DRAG_THRESHOLD = 6
local function clampLauncher(position)
	local bounds, size = root.AbsoluteSize, launcher.AbsoluteSize
	return Vector2.new(math.clamp(position.X, 0, math.max(0, bounds.X - size.X)), math.clamp(position.Y, 0, math.max(0, bounds.Y - size.Y)))
end
local function positionLauncher(position)
	position = clampLauncher(position)
	launcher.Position, launcherPositioned = UDim2.fromOffset(position.X, position.Y), true
	prefs.launcherX, prefs.launcherY = position.X, position.Y
	screen:SetAttribute("LauncherX", position.X)
	screen:SetAttribute("LauncherY", position.Y)
end
connect(launcher.InputBegan, function(input)
	if dragInput or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
	dragInput, dragged = input, false
	dragStart = Vector2.new(input.Position.X, input.Position.Y)
	launcherStart = launcher.AbsolutePosition - root.AbsolutePosition
end)
connect(UserInputService.InputChanged, function(input)
	if not dragInput then return end
	local touch = dragInput.UserInputType == Enum.UserInputType.Touch
	if (touch and input ~= dragInput) or (not touch and input.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
	local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
	if delta.Magnitude >= DRAG_THRESHOLD then dragged = true end
	if dragged and not prefs.topbar then positionLauncher(launcherStart + delta) end
end)
connect(UserInputService.InputEnded, function(input)
	if input ~= dragInput then return end
	local releasedPosition = Vector2.new(input.Position.X, input.Position.Y) - root.AbsolutePosition
	local start, size = launcher.AbsolutePosition - root.AbsolutePosition, launcher.AbsoluteSize
	local releasedInside = releasedPosition.X >= start.X and releasedPosition.X <= start.X + size.X and releasedPosition.Y >= start.Y and releasedPosition.Y <= start.Y + size.Y
	dragInput = nil
	if dragged and not prefs.topbar then savePrefs() end
	if (not dragged or prefs.topbar) and releasedInside then setOpen(not isOpen) end
end)
connect(launcher.Activated, function(input)
	if input and (input.UserInputType.Name:match("^Gamepad") or input.UserInputType == Enum.UserInputType.Keyboard) then setOpen(not isOpen) end
end)
connect(UserInputService.WindowFocusReleased, function() dragInput = nil dragged = false end)
connect(UserInputService.InputBegan, function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.M or input.KeyCode == Enum.KeyCode.RightShift then setOpen(not isOpen) end
end)
local function cleanup()
	if destroyed then return end
	destroyed = true
	if cancelClipboardRequest then cancelClipboardRequest() end
	if catalog then catalog.cleanup() end
	disconnectList(connections) disconnectList(tabConnections) disconnectList(snippetConnections)
	cleanupIcons()
	blur:Destroy()
end
placeLauncher = function()
	local function plate(merged)
		launcherPlate.Position = UDim2.fromOffset(merged and -44 or 0, 0)
		launcherPlate.Size = UDim2.fromOffset(merged and 92 or 44, 44)
	end
	if not prefs.topbar then
		plate(false)
		if prefs.launcherX >= 0 then positionLauncher(Vector2.new(prefs.launcherX, prefs.launcherY)) else launcher.Position = UDim2.new(1, -60, 0, 64) end
		return
	end
	local guiService = game:GetService("GuiService")
	local right, top, origin = 208, 12, Vector2.new(0, 58)
	pcall(function()
		local inset = guiService.TopbarInset
		if inset.Height > 0 then right, top = inset.Min.X, inset.Min.Y + inset.Height - 46 end
		origin = guiService:GetGuiInset()
	end)
	local x, below = right, false
	pcall(function()
		for _ = 1, 24 do
			local edge
			for _, probe in ipairs({ x + 4, x + 22, x + 40 }) do
				for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(probe, top + 22 - origin.Y)) do
					if not object:IsDescendantOf(screen) and object.AbsoluteSize.X <= 320 and object.AbsoluteSize.Y <= 64 then
						edge = math.max(edge or 0, object.AbsolutePosition.X + object.AbsoluteSize.X)
					end
				end
			end
			if not edge then break end
			x = edge + 8
		end
		if x > root.AbsoluteSize.X - 60 then x, below = right, true end
	end)
	local merged = x == right and not below
	plate(merged)
	launcher.Position = UDim2.fromOffset((merged and right - 4 or x) - root.AbsolutePosition.X - origin.X, top + (below and 50 or 0) - root.AbsolutePosition.Y - origin.Y)
end
pcall(function() connect(game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"), placeLauncher) end)
for _, delay in ipairs({ 1.5, 5 }) do
	task.delay(delay, function() if not destroyed then placeLauncher() end end)
end
task.spawn(function()
	while not destroyed do
		task.wait(1)
		if not destroyed and prefs.topbar and launcher.Visible then placeLauncher() end
	end
end)
fit = function()
	local size = root.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return end
	local limit = math.min((size.X - 16) / WINDOW_W, (size.Y - 48) / WINDOW_H)
	scale.Scale = math.max(0.05, math.min(math.min(size.X * 0.86 / WINDOW_W, 2.2) * prefs.uiScale, limit))
	local reachX = math.max(0, (size.X - WINDOW_W * scale.Scale) / 2 - 4)
	local reachY = math.max(0, (size.Y - WINDOW_H * scale.Scale) / 2 - 20)
	local reachDown = math.max(reachY, size.Y / 2 + (WINDOW_H / 2 - 56) * scale.Scale)
	prefs.offsetX, prefs.offsetY = math.clamp(prefs.offsetX, -reachX, reachX), math.clamp(prefs.offsetY, -reachY, reachDown)
	local y, keyboard = prefs.offsetY, 0
	pcall(function() if UserInputService.OnScreenKeyboardVisible then keyboard = UserInputService.OnScreenKeyboardSize.Y end end)
	if keyboard > 0 then
		local half = WINDOW_H * scale.Scale / 2
		y = math.max(half - size.Y / 2, math.min(y, size.Y / 2 - keyboard - 6 - half))
	end
	stage.Position = UDim2.new(0.5, prefs.offsetX, 0.5, y)
	anim.toastScale.Scale = math.clamp(scale.Scale * 0.8, 1, 2)
	placeLauncher()
end
local windowDrag = nil
connect(grabber.InputBegan, function(input)
	if windowDrag or not prefs.draggable or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
	windowDrag = { input = input, start = Vector2.new(input.Position.X, input.Position.Y), origin = Vector2.new(prefs.offsetX, prefs.offsetY) }
end)
connect(UserInputService.InputChanged, function(input)
	if not windowDrag then return end
	local touch = windowDrag.input.UserInputType == Enum.UserInputType.Touch
	if (touch and input ~= windowDrag.input) or (not touch and input.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
	local delta = Vector2.new(input.Position.X, input.Position.Y) - windowDrag.start
	prefs.offsetX, prefs.offsetY = windowDrag.origin.X + delta.X, windowDrag.origin.Y + delta.Y
	fit()
end)
connect(UserInputService.InputEnded, function(input)
	if not windowDrag or input ~= windowDrag.input then return end
	windowDrag = nil
	savePrefs()
end)
connect(UserInputService.WindowFocusReleased, function() windowDrag = nil end)
pcall(function() connect(UserInputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"), fit) end)
connect(root:GetPropertyChangedSignal("AbsoluteSize"), fit)
connect(editor:GetPropertyChangedSignal("Text"), function()
	if cancelClipboardRequest then cancelClipboardRequest() end
	if not switchingTab then
		local tab = activeTab()
		if tab then
			anim.history.record(tab, editor.Text)
			tab.source = editor.Text
		end
	end
	updateEditor()
end)
connect(editor:GetPropertyChangedSignal("CursorPosition"), updateSelection)
connect(editor:GetPropertyChangedSignal("SelectionStart"), updateSelection)
connect(editor.Focused, function()
	focusGeneration += 1
	local generation, restore = focusGeneration, requestedFocusRestore
	requestedFocusRestore = nil
	if not restore then updateSelection() return end
	task.defer(function()
		if not destroyed and screen.Parent and editor:IsFocused() and generation == focusGeneration and activeTabId == restore.tabId then
			editor.CursorPosition = math.clamp(restore.cursor, 1, #editor.Text + 1)
			editor.SelectionStart = restore.selection
			updateSelection()
		end
	end)
end)
connect(editor.FocusLost, function()
	focusGeneration += 1
	requestedFocusRestore = nil
	saveActiveTab()
	caret.Visible = false
end)
connect(codeScroll:GetPropertyChangedSignal("CanvasPosition"), function() syncGutter() updateSelection(true) if not switchingTab then local tab = activeTab() if tab then tab.scroll = codeScroll.CanvasPosition end end end)
connect(scale:GetPropertyChangedSignal("Scale"), function()
	syncGutter()
	updateSelection()
end)
connect(RunService.RenderStepped, function()
	if destroyed then return end
	if (hostScript and not hostScript:IsDescendantOf(game)) or not screen:IsDescendantOf(uiParent) then cleanup() screen:Destroy() return end
	caret.Visible = activeTab() ~= nil and isOpen and currentPage == "editor" and editor:IsFocused() and (os.clock() - lastCursorChange) % 1.1 < 0.65
end)
connect(screen.Destroying, cleanup)
if hostScript then
	connect(hostScript.Destroying, function() cleanup() screen:Destroy() end)
end
local function playIntro(done)
	local size = root.AbsoluteSize
	local unit = math.clamp(math.min(size.X, size.Y) / 640, 0.82, 1.5)
	local function play(object, duration, goal, style, direction)
		local tween = TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), goal)
		tween:Play()
		return tween
	end
	local card = make("CanvasGroup", { Name = "Intro", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(210, 190), BackgroundColor3 = C.black, GroupTransparency = 1, ZIndex = 80 }, root)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, card)
	local outline = make("UIStroke", { Color = C.stroke, Transparency = 1, Thickness = 1 }, card)
	local cardScale = make("UIScale", { Scale = unit * 0.94 }, card)
	local glow = make("CanvasGroup", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(105, 80), Size = UDim2.fromOffset(190, 190), BackgroundTransparency = 1, GroupTransparency = 0.6 }, card)
	local glowScale = make("UIScale", { Scale = 0.92 }, glow)
	for ring = 1, 20 do
		local disc = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30 + ring * 6, 30 + ring * 6), BackgroundColor3 = C.active, BackgroundTransparency = 0.975 }, glow)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
	end
	for _, radius in ipairs({ 3, 6 }) do
		for step = 0, 5 do
			local angle = step * math.pi / 3 + radius
			mitviaLogo(glow, UDim2.new(0.5, -42 + math.cos(angle) * radius, 0.5, -37 + math.sin(angle) * radius), UDim2.fromOffset(84, 75), radius < 4 and 0.84 or 0.91)
		end
	end
	local mark = make("CanvasGroup", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(105, 80), Size = UDim2.fromOffset(88, 80), BackgroundTransparency = 1 }, card)
	mitviaLogo(mark, UDim2.fromOffset(2, 2), UDim2.fromOffset(84, 75))
	local sheen = make("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.accent), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)), ColorSequenceKeypoint.new(1, C.accent) }) }, mark)
	label(card, "Mitvia", UDim2.fromOffset(0, 131), UDim2.fromOffset(210, 20), { TextSize = 16, TextColor3 = C.active, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center })
	local stepLabel = label(card, "", UDim2.fromOffset(8, 152), UDim2.fromOffset(194, 16), { TextSize = 12, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
	local track = make("Frame", { Name = "Progress", Position = UDim2.fromOffset(55, 175), Size = UDim2.fromOffset(100, 2), BackgroundColor3 = C.hover }, card)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.active }, track)
	task.wait(0.2)
	if destroyed then return end
	play(card, 0.24, { GroupTransparency = 0 }, Enum.EasingStyle.Quad)
	play(outline, 0.24, { Transparency = 0.5 }, Enum.EasingStyle.Quad)
	play(cardScale, 0.28, { Scale = unit }, Enum.EasingStyle.Quad)
	local pulse = TweenService:Create(glow, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { GroupTransparency = 0.05 })
	local breathe = TweenService:Create(glowScale, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.1 })
	local sweep = TweenService:Create(sheen, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 0.1), { Offset = Vector2.new(1, 0) })
	pulse:Play() breathe:Play() sweep:Play()
	local steps = { "Loading icons", "Preparing editor", "Connecting console", "Ready" }
	play(fill, #steps * 0.42, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for _, step in ipairs(steps) do
		if destroyed then return end
		stepLabel.Text = T(step)
		task.wait(0.42)
	end
	pulse:Cancel() breathe:Cancel()
	play(card, 0.18, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	play(outline, 0.18, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	play(cardScale, 0.18, { Scale = unit * 0.95 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.18)
	sweep:Cancel()
	card:Destroy()
	if not destroyed then done() end
end
do
local steps = {
	{ page = "home", title = "Welcome to Mitvia", body = "A short walk through the window. Tap Next to continue or Skip to leave." },
	{ page = "home", title = "Navigation", body = "These icons switch between Home, Editor, Scripts, Console and Settings.", targets = function() return { rail } end },
	{ page = "home", title = "Home", body = "Jump to any page, run a quick script in one tap and watch your FPS, ping and player count.", targets = function()
		local found = { pages.home:FindFirstChild("Session") }
		for _, child in ipairs(pages.home:GetChildren()) do
			if child.Name:sub(1, 5) == "Quick" then table.insert(found, child) end
		end
		return found
	end },
	{ page = "editor", title = "Editor", body = "Write or paste a script here. Use + for another tab, tap a tab to rename it, then press Run.", targets = function() return { tabBar, addTabButton } end },
	{ page = "editor", title = "Undo, redo and copy", body = "Step back or forward through your edits, or copy the whole script.", targets = function() return { pages.editor:FindFirstChild("Undo"), pages.editor:FindFirstChild("CopyAll") } end },
	{ page = "editor", title = "Save and run", body = "Save keeps the script in your Local list. Run executes it and shows the result as a notification.", targets = function() return { editorSave, executeButton } end },
	{ page = "scripts", title = "Scripts", body = "Your saved scripts are under Local. ScriptBlox and RobloxScripts search thousands more. Use Filters to narrow the results.", targets = function() return { pages.scripts:FindFirstChild("LocalScriptsTab"), pages.scripts:FindFirstChild("HaxHellTab") } end },
	{ page = "scripts", title = "Favorites and recent", body = "Star a script online to keep it under Favorites. Scripts you run from the hub appear under Recent.", targets = function() return { pages.scripts:FindFirstChild("LocalViews") } end },
	{ page = "workspace", title = "Console", body = "Everything the game and your scripts print shows up here, including errors.", targets = function() return { pages.workspace:FindFirstChild("ConsoleOutput") } end },
	{ page = "workspace", title = "Filter and save", body = "Filter by type, tap a line to copy it, or use Save all to write the log to a file.", targets = function() return { pages.workspace:FindFirstChild("FilterAll"), pages.workspace:FindFirstChild("SaveConsole") } end },
	{ page = "settings", title = "Settings", body = "Change the language and interface size here. Scroll down for Anti-AFK, the FPS cap and server tools.", targets = function()
		local rows = pages.settings.Rows
		return { rows:FindFirstChild("UISize"), rows:FindFirstChild("Language"), rows:FindFirstChild("EditorFont"), rows:FindFirstChild("Position") }
	end },
	{ page = "home", title = "Show and hide", body = "Tap the Mitvia button at any time to hide this window or bring it back. The tour ends here.", launcher = true },
}
local CARD_W = 240
local PANEL_X, PANEL_Y, PANEL_W, PANEL_H = 58, 2, 418, 202
local ui, stepIndex, token = nil, 0, 0
local function endTour()
	token += 1
	stepIndex = 0
	prefs.tourSeen = true
	savePrefs()
	local old = ui
	ui = nil
	if not old then return end
	if old.launcherRing then old.launcherRing:Destroy() end
	old.layer.Active = false
	for _, shade in ipairs(old.shades) do TweenService:Create(shade, motion(0.2), { BackgroundTransparency = 1 }):Play() end
	TweenService:Create(old.railShade, motion(0.2), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(old.outline, motion(0.2), { Transparency = 1 }):Play()
	local tween = TweenService:Create(old.card, motion(0.2), { GroupTransparency = 1 })
	tween.Completed:Connect(function()
		old.layer:Destroy()
		old.railShade:Destroy()
		old.panelShade:Destroy()
	end)
	tween:Play()
end
local showStep
local function build()
	ui = { shades = {} }
	ui.layer = make("TextButton", { Name = "TourLayer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 55 }, window)
	ui.railShade = make("Frame", { Name = "TourShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 50 }, rail)
	round(ui.railShade, 7)
	ui.panelShade = make("CanvasGroup", { Name = "TourShade", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50 }, panel)
	round(ui.panelShade, 7)
	for index = 1, 4 do
		ui.shades[index] = make("Frame", { Name = "Plate" .. index, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1 }, ui.panelShade)
	end
	ui.ring = make("Frame", { Name = "TourRing", Position = UDim2.fromOffset(239, 103), BackgroundTransparency = 1 }, ui.layer)
	round(ui.ring, 5)
	ui.outline = make("UIStroke", { Color = C.active, Thickness = 1.5, Transparency = 1 }, ui.ring)
	if prefs.animations then
		TweenService:Create(ui.outline, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 2.6 }):Play()
	end
	ui.card = make("CanvasGroup", { Name = "Tour", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(239, 113), Size = UDim2.fromOffset(CARD_W, 96), BackgroundColor3 = C.hover, GroupTransparency = 1, Active = true }, ui.layer)
	round(ui.card, 8)
	stroke(ui.card, 0.35)
	ui.title = label(ui.card, "", UDim2.fromOffset(12, 9), UDim2.fromOffset(CARD_W - 64, 16), { Name = "Title", TextSize = 12, TextColor3 = C.active, Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd })
	ui.count = label(ui.card, "", UDim2.fromOffset(CARD_W - 52, 9), UDim2.fromOffset(40, 16), { Name = "Step", TextSize = 9, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Right })
	ui.body = label(ui.card, "", UDim2.fromOffset(12, 28), UDim2.fromOffset(CARD_W - 24, 30), { Name = "Body", TextSize = 10, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	local track = make("Frame", { Name = "Progress", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -6), Size = UDim2.new(1, -24, 0, 2), BackgroundColor3 = C.hover }, ui.card)
	ui.fill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.active }, track)
	local function button(name, x, width, primary)
		local object = make("TextButton", { Name = name, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -14), Size = UDim2.fromOffset(width, 22), BackgroundColor3 = primary and C.active or C.hover, Text = "", TextColor3 = primary and C.black or C.text, TextSize = 10, Font = primary and Enum.Font.GothamBold or Enum.Font.Ubuntu, AutoButtonColor = false }, ui.card)
		round(object, 4)
		return object
	end
	ui.back = button("TourBack", 12, 52)
	ui.skip = button("TourSkip", CARD_W - 12 - 58 - 6 - 52, 52)
	ui.next = button("TourNext", CARD_W - 12 - 58, 58, true)
	ui.back.Activated:Connect(function() if stepIndex > 1 then showStep(stepIndex - 1) end end)
	ui.skip.Activated:Connect(endTour)
	ui.next.Activated:Connect(function() showStep(stepIndex + 1) end)
	TweenService:Create(ui.card, motion(0.25), { GroupTransparency = 0 }):Play()
end
local function targetRect(step)
	if not step.targets then return nil end
	local factor = math.max(scale.Scale, 0.05)
	local origin = window.AbsolutePosition
	local left, top, right, bottom
	for _, object in ipairs(step.targets()) do
		local position, size = (object.AbsolutePosition - origin) / factor, object.AbsoluteSize / factor
		left, top = math.min(left or position.X, position.X), math.min(top or position.Y, position.Y)
		right, bottom = math.max(right or 0, position.X + size.X), math.max(bottom or 0, position.Y + size.Y)
	end
	if not left then return nil end
	return { x0 = math.max(3, left - 4), y0 = math.max(3, top - 4), x1 = math.min(WINDOW_W + 1, right + 4), y1 = math.min(WINDOW_H + 1, bottom + 4) }
end
local function place(step, index)
	if not ui then return end
	local rect = targetRect(step)
	local info = motion(0.38)
	local onRail = rect ~= nil and rect.x1 <= PANEL_X
	TweenService:Create(ui.railShade, info, { BackgroundTransparency = onRail and 1 or 0.5 }):Play()
	local x0, y0, x1, y1 = PANEL_W / 2, PANEL_H / 2, PANEL_W / 2, PANEL_H / 2
	if rect and not onRail then
		x0, y0 = math.clamp(rect.x0 - PANEL_X, 0, PANEL_W), math.clamp(rect.y0 - PANEL_Y, 0, PANEL_H)
		x1, y1 = math.clamp(rect.x1 - PANEL_X, 0, PANEL_W), math.clamp(rect.y1 - PANEL_Y, 0, PANEL_H)
	end
	local plates = {
		{ 0, 0, PANEL_W, y0 },
		{ 0, y1, PANEL_W, PANEL_H - y1 },
		{ 0, y0, x0, y1 - y0 },
		{ x1, y0, PANEL_W - x1, y1 - y0 },
	}
	for at, plate in ipairs(plates) do
		TweenService:Create(ui.shades[at], info, { Position = UDim2.fromOffset(plate[1], plate[2]), Size = UDim2.fromOffset(plate[3], plate[4]), BackgroundTransparency = 0.5 }):Play()
	end
	if rect then
		TweenService:Create(ui.ring, info, { Position = UDim2.fromOffset(rect.x0, rect.y0), Size = UDim2.fromOffset(rect.x1 - rect.x0, rect.y1 - rect.y0) }):Play()
	end
	TweenService:Create(ui.outline, motion(0.25), { Transparency = rect and 0 or 1 }):Play()
	if ui.launcherRing then ui.launcherRing:Destroy() ui.launcherRing = nil end
	if step.launcher then
		ui.launcherRing = make("Frame", { Name = "TourRing", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 60 }, launcher)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.launcherRing)
		local outline = make("UIStroke", { Color = C.active, Thickness = 1.5 }, ui.launcherRing)
		if prefs.animations then
			TweenService:Create(outline, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.8 }):Play()
		end
	end
	local title, body = T(step.title), T(step.body)
	local bodyHeight = TextService:GetTextSize(body, 10, Enum.Font.Ubuntu, Vector2.new(CARD_W - 24, 1000)).Y
	local height = 28 + bodyHeight + 10 + 22 + 14
	ui.title.Text, ui.body.Text, ui.count.Text = title, body, index .. " / " .. #steps
	ui.body.Size = UDim2.fromOffset(CARD_W - 24, bodyHeight + 2)
	local last = index == #steps
	ui.back.Visible, ui.skip.Visible = index > 1, not last
	i18n.apply({ object = ui.back, key = "Back", width = 44, prop = "Text", size = 10 })
	i18n.apply({ object = ui.skip, key = "Skip", width = 44, prop = "Text", size = 10 })
	i18n.apply({ object = ui.next, key = last and "Done" or "Next", width = 50, prop = "Text", size = 10 })
	TweenService:Create(ui.fill, info, { Size = UDim2.fromScale(index / #steps, 1) }):Play()
	local fullW, fullH = WINDOW_W + 4, WINDOW_H + 4
	local x, y = PANEL_X + PANEL_W / 2, fullH / 2
	if rect then
		local middle = math.clamp((rect.x0 + rect.x1) / 2, CARD_W / 2 + 4, fullW - CARD_W / 2 - 4)
		if rect.y1 + 8 + height <= fullH - 4 then
			x, y = middle, rect.y1 + 8 + height / 2
		elseif rect.y0 - 8 - height >= 4 then
			x, y = middle, rect.y0 - 8 - height / 2
		elseif rect.x1 + 10 + CARD_W <= fullW - 4 then
			x, y = rect.x1 + 10 + CARD_W / 2, math.clamp((rect.y0 + rect.y1) / 2, height / 2 + 4, fullH - height / 2 - 4)
		elseif rect.x0 - 10 - CARD_W >= 4 then
			x, y = rect.x0 - 10 - CARD_W / 2, math.clamp((rect.y0 + rect.y1) / 2, height / 2 + 4, fullH - height / 2 - 4)
		else
			y = fullH - height / 2 - 8
		end
	end
	TweenService:Create(ui.card, info, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CARD_W, height) }):Play()
end
showStep = function(index)
	local step = steps[index]
	if destroyed then return end
	if not step then endTour() return end
	if not ui then build() end
	stepIndex = index
	token += 1
	local turn = token
	local moving = currentPage ~= step.page
	showPage(step.page)
	if step.page == "settings" then pcall(function() pages.settings.Rows.CanvasPosition = Vector2.zero end) end
	if moving and prefs.animations then
		TweenService:Create(ui.outline, motion(0.12), { Transparency = 1 }):Play()
		task.delay(0.36, function()
			if turn == token and not destroyed then place(step, index) end
		end)
	else
		task.defer(function()
			if turn == token and not destroyed then place(step, index) end
		end)
	end
end
anim.startTour = function()
	if destroyed or stepIndex > 0 then return end
	if not isOpen then setOpenEvent:Fire(true) end
	anim.tourPending = true
	i18n.pick(true)
end
anim.beginTour = function()
	if destroyed or stepIndex > 0 then return end
	showStep(1)
end
end
i18n.refresh = function()
	if destroyed then return end
	rebuildSnippets()
	catalog.relocalize()
	applyStreamer()
	logCounter.Text = anim.logCount(#logEntries)
	anim.layoutConsole()
end
updateEditor()
renderTabs()
rebuildSnippets()
fit()
showPage("home", true)
local startOpen = not hostScript or hostScript:GetAttribute("StartOpen") ~= false
anim.languageGate = function(done)
	if prefs.languageChosen then done() return end
	local unit = math.clamp(root.AbsoluteSize.Y / 330, 0.8, 1.6)
	local shade = make("Frame", { Name = "LanguageShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Active = true, ZIndex = 78 }, root)
	local card = make("CanvasGroup", { Name = "LanguageGate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(338, 184), BackgroundColor3 = C.black, GroupTransparency = 1, ZIndex = 80 }, root)
	round(card, 10)
	stroke(card, 0.5)
	local cardScale = make("UIScale", { Scale = unit * 0.9 }, card)
	mitviaLogo(card, UDim2.fromOffset(16, 12), UDim2.fromOffset(24, 22))
	label(card, T("Choose your language"), UDim2.fromOffset(48, 12), UDim2.fromOffset(274, 22), { TextSize = 14, TextColor3 = C.active, Font = Enum.Font.GothamBold })
	local picked = false
	for index, code in ipairs(i18n.order) do
		local home = UDim2.fromOffset(14 + ((index - 1) % 2) * 158, 46 + math.floor((index - 1) / 2) * 32)
		local caption = code == "en" and i18n.english[code] or i18n.english[code] .. " (" .. i18n.names[code] .. ")"
		local option = make("TextButton", { Name = "Pick_" .. code, Position = home + UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(152, 26), BackgroundColor3 = C.button, Text = caption, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Ubuntu, AutoButtonColor = false }, card)
		round(option, 4)
		stroke(option, 0.87)
		TweenService:Create(option, TweenInfo.new(prefs.animations and 0.32 or 0, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, prefs.animations and 0.15 + (index - 1) * 0.035 or 0), { Position = home }):Play()
		connect(option.Activated, function()
			if picked or destroyed then return end
			picked = true
			option.BackgroundColor3, option.TextColor3 = C.active, C.black
			prefs.language, prefs.languageChosen, anim.pickedAtStart = code, true, true
			anim.languageButton.Text = i18n.names[code]
			anim.languageButton:SetAttribute("Language", code)
			i18n.set(code)
			if code ~= "en" then notify(T("Translations may not be 100% accurate"), "info") end
			savePrefs()
			task.wait(prefs.animations and 0.3 or 0)
			TweenService:Create(shade, motion(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(card, motion(0.3), { GroupTransparency = 1 }):Play()
			TweenService:Create(cardScale, motion(0.3), { Scale = unit * 1.06 }):Play()
			task.wait(prefs.animations and 0.3 or 0)
			card:Destroy()
			shade:Destroy()
			if not destroyed then done() end
		end)
	end
	TweenService:Create(shade, motion(0.35), { BackgroundTransparency = 0.45 }):Play()
	TweenService:Create(card, motion(0.35), { GroupTransparency = 0 }):Play()
	TweenService:Create(cardScale, motion(0.5, Enum.EasingStyle.Back), { Scale = unit }):Play()
end
anim.keyGate = function(done)
	if not KEY_SYSTEM.enabled then done() return end
	local function valid(key)
		local ok, result, expiry = pcall(KEY_SYSTEM.check, key)
		expiry = ok and type(expiry) == "number" and expiry == expiry and expiry or nil
		local good = ok and result == true and (expiry == nil or expiry > os.time())
		if good then
			anim.keyActive, anim.keyExpiry = true, expiry
			if anim.refreshAccount then anim.refreshAccount() end
		end
		return good, ok
	end
	local stored
	pcall(function()
		if type(isfile) == "function" and type(readfile) == "function" and isfile(KEY_SYSTEM.file) then stored = readfile(KEY_SYSTEM.file) end
	end)
	if type(stored) == "string" and stored ~= "" and valid(stored) then done() return end
	local size = root.AbsoluteSize
	local unit = math.clamp(size.Y / 330, 0.8, 1.6)
	local warning = Color3.fromRGB(227, 139, 146)
	local shade = make("Frame", { Name = "KeyShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Active = true, ZIndex = 78 }, root)
	local rest, lifted = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.3)
	local card = make("CanvasGroup", { Name = "KeySystem", AnchorPoint = Vector2.new(0.5, 0.5), Position = rest, Size = UDim2.fromOffset(300, 146), BackgroundColor3 = C.black, GroupTransparency = 1, ZIndex = 80 }, root)
	round(card, 10)
	stroke(card, 0.5)
	local cardScale = make("UIScale", { Scale = unit * (prefs.animations and 0.94 or 1) }, card)
	local outline = card:FindFirstChildOfClass("UIStroke")
	if outline then outline.Transparency = 1 end
	local function zoom(shown)
		local direction = shown and Enum.EasingDirection.Out or Enum.EasingDirection.In
		TweenService:Create(cardScale, motion(shown and 0.28 or 0.18, Enum.EasingStyle.Quad, direction), { Scale = unit * (shown and 1 or 0.95) }):Play()
		TweenService:Create(card, motion(shown and 0.24 or 0.18, Enum.EasingStyle.Quad, direction), { GroupTransparency = shown and 0 or 1 }):Play()
		if outline then TweenService:Create(outline, motion(shown and 0.24 or 0.18, Enum.EasingStyle.Quad, direction), { Transparency = shown and 0.5 or 1 }):Play() end
	end
	mitviaLogo(card, UDim2.fromOffset(18, 15), UDim2.fromOffset(30, 27))
	label(card, "Mitvia", UDim2.fromOffset(58, 11), UDim2.fromOffset(200, 20), { TextSize = 16, TextColor3 = C.active, Font = Enum.Font.GothamBold })
	label(card, T("Enter your key to continue"), UDim2.fromOffset(58, 30), UDim2.fromOffset(200, 14), { TextSize = 10, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd })
	label(card, KEY_SYSTEM.info or T("Get a key from Mitvia and paste it here."), UDim2.fromOffset(18, 47), UDim2.fromOffset(264, 13), { Name = "KeyInfo", TextSize = 9, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd })
	local box = make("TextBox", { Name = "KeyInput", Position = UDim2.fromOffset(18, 66), Size = UDim2.fromOffset(264, 30), BackgroundColor3 = C.button, Text = "", PlaceholderText = T("Paste your key"), PlaceholderColor3 = C.muted, TextColor3 = C.text, TextSize = 12, Font = Enum.Font.Ubuntu, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd }, card)
	round(box, 5)
	stroke(box, 0.8)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, box)
	connect(box:GetPropertyChangedSignal("Text"), function() box.Font = box.Text == "" and Enum.Font.Ubuntu or Enum.Font.Code end)
	if type(getclipboard) == "function" or type(get_clipboard) == "function" then
		box:FindFirstChildOfClass("UIPadding").PaddingRight = UDim.new(0, 34)
		local paste = make("TextButton", { Name = "PasteKey", Position = UDim2.fromOffset(254, 70), Size = UDim2.fromOffset(24, 22), BackgroundColor3 = C.hover, Text = "", AutoButtonColor = false, ZIndex = box.ZIndex + 1 }, card)
		round(paste, 3)
		hover(paste, C.hover, C.tabActive)
		make("UIScale", { Scale = 0.55 }, icon(paste, "paste", C.text))
		connect(paste.Activated, function()
			local ok, text = pcall(function() return readClipboard:Invoke() end)
			text = ok and type(text) == "string" and text:match("^%s*([^\r\n]*)") or ""
			local valid, count = pcall(utf8.len, text)
			if text ~= "" and #text <= 256 and valid and count then box.Text = (text:gsub("%s+$", "")) end
		end)
	end
	local note = label(card, "", UDim2.fromOffset(18, 99), UDim2.fromOffset(264, 14), { Name = "KeyStatus", TextSize = 9, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false })
	local getKey = actionButton(card, "GetKey", "Get key", 18, 128, "paste", 104, 28, 11, nil, true)
	local verify = actionButton(card, "VerifyKey", "Verify", 154, 128, "arrow", 104, 28, 11, true, true)
	local busy, finished = false, false
	anim.keyPending = true
	local dismiss = make("TextButton", { Name = "CloseKey", Position = UDim2.fromOffset(264, 12), Size = UDim2.fromOffset(22, 20), BackgroundColor3 = C.button, Text = "", AutoButtonColor = false, ZIndex = 5 }, card)
	round(dismiss, 4)
	stroke(dismiss, 0.85)
	make("UIScale", { Scale = 0.55 }, icon(dismiss, "close", C.active))
	hover(dismiss, C.button, Color3.fromRGB(150, 52, 60))
	local function tuck(away)
		if finished or destroyed then return end
		box:ReleaseFocus()
		anim.keyReturn = away and function() tuck(false) end or nil
		if not away then card.Visible, shade.Visible = true, true end
		launcher.Visible = away
		if away then placeLauncher() end
		TweenService:Create(shade, motion(0.25), { BackgroundTransparency = away and 1 or 0.45 }):Play()
		if not away then cardScale.Scale = unit * (prefs.animations and 0.94 or 1) end
		zoom(not away)
		if away then
			task.delay(prefs.animations and 0.25 or 0, function()
				if anim.keyReturn and card.Parent then card.Visible, shade.Visible = false, false end
			end)
		end
	end
	connect(dismiss.Activated, function() if not busy then tuck(true) end end)
	local function say(text, color)
		note.Text, note.TextColor3 = text, color or C.muted
		local shown = text ~= ""
		if shown then note.Visible = true end
		local y = shown and 118 or 104
		TweenService:Create(card, motion(0.2), { Size = UDim2.fromOffset(300, y + 42) }):Play()
		TweenService:Create(getKey, motion(0.2), { Position = UDim2.fromOffset(18, y) }):Play()
		TweenService:Create(verify, motion(0.2), { Position = UDim2.fromOffset(154, y) }):Play()
		if not shown then note.Visible = false end
	end
	connect(getKey.Activated, function()
		local copy = type(setclipboard) == "function" and setclipboard or type(toclipboard) == "function" and toclipboard
		if copy and pcall(copy, KEY_SYSTEM.link) then say(T("Key link copied") .. " · " .. KEY_SYSTEM.link) else say(KEY_SYSTEM.link) end
	end)
	local function submit()
		if busy or finished or destroyed then return end
		local key = box.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if key == "" then say(T("Enter a key first"), warning) return end
		busy = true
		say(T("Checking key…"))
		task.spawn(function()
			local good, ran = valid(key)
			busy = false
			if destroyed then return end
			if not good then
				say(T(ran and "Invalid key" or "Could not check the key"), warning)
				if prefs.animations then
					local home = box:IsFocused() and lifted or rest
					card.Position = home + UDim2.fromOffset(8, 0)
					TweenService:Create(card, TweenInfo.new(0.4, Enum.EasingStyle.Elastic), { Position = home }):Play()
				end
				return
			end
			finished = true
			say(T("Key accepted"), C.success)
			pcall(function() if type(writefile) == "function" then writefile(KEY_SYSTEM.file, key) end end)
			box:ReleaseFocus()
			task.wait(0.55)
			TweenService:Create(shade, motion(0.2), { BackgroundTransparency = 1 }):Play()
			zoom(false)
			task.wait(prefs.animations and 0.2 or 0)
			card:Destroy()
			shade:Destroy()
			anim.keyPending, anim.keyReturn = nil, nil
			if not destroyed then done() end
		end)
	end
	connect(verify.Activated, submit)
	connect(box.Focused, function() TweenService:Create(card, motion(0.25), { Position = lifted }):Play() end)
	connect(box.FocusLost, function(enter)
		TweenService:Create(card, motion(0.25), { Position = rest }):Play()
		if enter then submit() end
	end)
	TweenService:Create(shade, motion(0.28), { BackgroundTransparency = 0.45 }):Play()
	zoom(true)
end
anim.loader = true
anim.enter = function()
	if destroyed then return end
    local autoexecOk, autoexecResult = pcall(mitvia.run_autoexec)
    if not autoexecOk then appendLog("Autoexec: " .. displayText(autoexecResult), Enum.MessageType.MessageError) end
    local queueOk, queueResult = pcall(mitvia.run_queueonteleport_cache)
    if not queueOk then appendLog("Queue on teleport: " .. displayText(queueResult), Enum.MessageType.MessageError) end
	setOpen(startOpen)
	if startOpen and not prefs.tourSeen then
		task.delay(0.6, anim.pickedAtStart and anim.beginTour or anim.startTour)
	elseif startOpen and not prefs.languageChosen then
		task.delay(0.45, function() i18n.pick(true) end)
	end
end
if anim.loader and prefs.animations then
	launcher.Visible = false
	task.spawn(playIntro, function() anim.languageGate(function() anim.keyGate(anim.enter) end) end)
else
	anim.languageGate(function() anim.keyGate(anim.enter) end)
end
