--[[ SurPlace — filtres de zone
     ns.Filtre("ici") rend une fonction (info, enTete) -> raison (texte) ou false, qui dit si une
     quête du journal se fait là où est le joueur, ou nil si on ne sait pas encore où il est. Une quête compte si
     elle est rangée sous le nom de la zone dans le journal, ou si un objectif ou son rendu est
     dans la zone. En instance, la zone est l'instance : mêmes règles, avec son nom en en-tête.
]]

local _, ns = ...

local TYPE = Enum.UIMapType

-- Une valeur « secrète » (contenu restreint) ne se compare pas : on la traite comme absente.
function ns.Lisible(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

-- Carte de zone (ou d'instance) qui contient mapID. Un bâtiment ou une grotte a sa propre carte,
-- rattachée à la zone ; une instance compte comme une destination à part.
local function ZoneDe(mapID)
    for _ = 1, 20 do
        if not mapID or mapID <= 0 then return nil end
        local info = C_Map.GetMapInfo(mapID)
        if not info or info.mapType < TYPE.Zone then return nil end
        if info.mapType == TYPE.Zone or info.mapType == TYPE.Dungeon then
            return mapID, info.name
        end
        mapID = info.parentMapID
    end
end

local function FiltreJournal(autre)
    local _, nomCarte = ZoneDe(C_Map.GetBestMapForUnit("player"))
    local noms = {}
    for _, nom in ipairs({ nomCarte or "", GetRealZoneText() or "", GetZoneText() or "", autre or "" }) do
        if nom ~= "" then noms[nom] = true end
    end
    if not next(noms) then return nil end
    return function(_, enTete)
        return enTete ~= nil and noms[enTete.title] == true and "rangée sous la zone"
    end
end

local function FiltreObjectifs()
    local carteJoueur = C_Map.GetBestMapForUnit("player")
    local zone = ZoneDe(carteJoueur)
    if not zone then return nil end

    local cache = { [zone] = zone }
    local function Resoudre(mapID)
        if not mapID or mapID <= 0 then return nil end
        if cache[mapID] == nil then cache[mapID] = ZoneDe(mapID) or false end
        return cache[mapID] or nil
    end

    -- Repères d'objectif et de rendu affichés sur la carte de la zone. Un repère qui remonte
    -- d'une carte enfant n'est gardé que si cette carte est dans la zone (pas une instance).
    local reperes = {}
    local function Lire(mapID)
        for _, p in ipairs(C_QuestLog.GetQuestsOnMap(mapID) or {}) do
            if not p.isQuestStart and not p.isMapIndicatorQuest then
                local origine = p.mapID
                local remonte = (p.childDepth or 0) > 0
                -- Carte d'origine inconnue : on laisse décider l'autre indice.
                local inconnue = remonte and (not origine or origine == mapID)
                if not inconnue and Resoudre(origine or mapID) == zone then
                    reperes[p.questID] = true
                end
            end
        end
    end
    Lire(zone)
    if carteJoueur and carteJoueur ~= zone then Lire(carteJoueur) end

    return function(info)
        local id = info.questID
        -- Rendue automatiquement, de n'importe où.
        if info.isAutoComplete and C_QuestLog.IsComplete(id) then return "à rendre de n'importe où" end
        if reperes[id] then return "repère sur la carte" end
        -- Carte de l'objectif (ou du rendu), sans les étapes de voyage intermédiaires.
        return Resoudre(GetQuestUiMapID(id, true)) == zone and "carte de l'objectif"
    end
end

-- Rangée sous le nom de la zone, ou objectif/rendu dans la zone. Hors instance, GetInstanceInfo
-- donne le nom du continent : on ne s'en sert qu'en instance.
local function FiltreIci()
    local instance = IsInInstance() and (GetInstanceInfo()) or nil
    local journal = FiltreJournal(instance)
    local objectifs = FiltreObjectifs()
    if not journal and not objectifs then return nil end
    return function(info, enTete)
        if C_QuestLog.IsFailed(info.questID) then return false end
        return (journal and journal(info, enTete)) or (objectifs and objectifs(info)) or false
    end
end

function ns.Filtre(mode)
    if mode == "ici" then return FiltreIci() end
end
