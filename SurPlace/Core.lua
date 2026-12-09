--[[ SurPlace — WoW Forever
     Filtre le suivi des quêtes selon la zone. Ne touche jamais au code du suivi de Blizzard :
     l'addon se contente d'ajouter et de retirer des quêtes suivies, comme le joueur le ferait.
     (Réécrire une fonction du suivi le « contamine » : chevauchements, objet de quête bloqué en
     combat.)

     État par personnage (SurPlaceDB) :
       mode       "manuel" ou "ici" ("ici" choisi d'office en entrant dans une instance)
       instance   le joueur était en instance au dernier passage (pour voir l'entrée, même
                  après une déconnexion)
       proches    trier le suivi par proximité (C_QuestLog.SortQuestWatches, le tri de Blizzard)
       enBas      descendre les quêtes à rendre en bas du suivi
       manuel     tant qu'un filtre est actif : le suivi choisi par le joueur, rendu au retour
                  en mode manuel (sa présence veut dire « à rendre au joueur »)
       epinglees  quêtes suivies à la main pendant un filtre : gardées même hors zone
       ecartees   quêtes retirées à la main pendant un filtre : plus jamais rajoutées
]]

local NOM, ns = ...

local MAX = Constants.QuestWatchConsts.MAX_QUEST_WATCHES
local DELAI = 0.3          -- regroupe la rafale d'événements d'un changement de zone
local AUTO = 5             -- secondes pendant lesquelles un ajout de Blizzard reste « automatique »

local db
local enMonde = false
local prevu, triPrevu, triEnAttente = false, false, false
local applique             -- quêtes que SurPlace a laissées suivies à son dernier passage
local auto = {}            -- [questID] = GetTime() d'une quête acceptée ou qui progresse

function ns.Dire(texte)
    print("|cff7fbf3fSurPlace|r : " .. texte)
end

local function Copie(t)
    local c = {}
    for k, v in pairs(t) do c[k] = v end
    return c
end

-- Quêtes suivies, en ensemble.
local function Suivies()
    local s = {}
    for i = 1, C_QuestLog.GetNumQuestWatches() do
        local id = ns.Lisible(C_QuestLog.GetQuestIDForQuestWatchIndex(i))
        if id then s[id] = true end
    end
    return s
end

-- Quêtes ordinaires du journal, dans l'ordre, avec leur en-tête. nil si le journal n'est pas
-- encore complet (connexion) : on réessaiera au prochain QUEST_LOG_UPDATE.
local function Journal()
    local liste, enTete = {}, nil
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if not info or not info.title then return nil end
        if info.isHeader then
            enTete = info
        elseif not info.isHidden and not info.isTask and not info.isBounty then
            liste[#liste + 1] = { info = info, enTete = enTete }
        end
    end
    return liste
end

-- Quêtes à rendre en bas : le suivi affiche les quêtes dans l'ordre de la liste de suivi, et
-- AddQuestWatch ajoute en fin de liste. On retire puis remet les quêtes finies, dans leur ordre,
-- seulement si une quête en cours se trouve après une quête finie. L'ensemble des quêtes suivies
-- ne change pas, donc NoterChangements n'y voit rien.
local function RangerARendre()
    if not db.enBas or InCombatLockdown() or not QuestUtil.CanRemoveQuestWatch() then return end
    local finies, vuFinie, desordre = {}, false, false
    for i = 1, C_QuestLog.GetNumQuestWatches() do
        local id = ns.Lisible(C_QuestLog.GetQuestIDForQuestWatchIndex(i))
        if id then
            if C_QuestLog.IsComplete(id) then
                finies[#finies + 1] = id
                vuFinie = true
            elseif vuFinie then
                desordre = true
            end
        end
    end
    if not desordre then return end
    for _, id in ipairs(finies) do C_QuestLog.RemoveQuestWatch(id) end
    for _, id in ipairs(finies) do C_QuestLog.AddQuestWatch(id) end
end

local function Trier()
    triPrevu = false
    if not db.proches then return end
    if InCombatLockdown() then triEnAttente = true return end
    triEnAttente = false
    C_QuestLog.SortQuestWatches()
    RangerARendre()
end

local function PrevoirTri()
    if triPrevu or not db or not db.proches then return end
    triPrevu = true
    C_Timer.After(1, Trier)
end

-- Ce que le joueur (ou Blizzard) a changé depuis notre dernier passage.
local function NoterChangements(actuelles, presentes)
    if not applique then return end
    local maintenant = GetTime()
    for id in pairs(actuelles) do
        if not applique[id] then
            db.manuel[id] = true
            if not (auto[id] and maintenant - auto[id] < AUTO) then
                db.epinglees[id], db.ecartees[id] = true, nil
            end
        end
    end
    for id in pairs(applique) do
        if not actuelles[id] and presentes[id] then
            db.manuel[id], db.epinglees[id], db.ecartees[id] = nil, nil, true
        end
    end
end

-- Pose le suivi voulu : retraits d'abord pour libérer des places, puis ajouts dans l'ordre de
-- priorité tant qu'il en reste. Rend true si quelque chose a changé.
local function Poser(cible, ordre, actuelles, presentes)
    local change = false
    for id in pairs(actuelles) do
        if presentes[id] and not cible[id] then
            C_QuestLog.RemoveQuestWatch(id)
            change = true
        end
    end
    for _, id in ipairs(ordre) do
        if not actuelles[id] then
            if C_QuestLog.GetNumQuestWatches() >= MAX then break end
            C_QuestLog.AddQuestWatch(id)
            change = true
        end
    end
    return change
end

local function EnDonjon()
    local dedans, genre = IsInInstance()
    return dedans and (genre == "party" or genre == "raid") or false
end

-- Entrée en instance : mode « Faisables ici », qui y suit les quêtes de l'instance. Il reste
-- à la sortie.
local function SuivreInstance()
    local dedans = EnDonjon()
    if dedans and not db.instance then db.mode = "ici" end
    db.instance = dedans or nil
end

local function Filtrer(mode)
    local journal = Journal()
    if not journal then return end

    if mode ~= "manuel" and not db.manuel then
        -- Début d'un filtre : on part du suivi tel que le joueur l'a laissé.
        db.manuel = Suivies()
        db.epinglees, db.ecartees = {}, {}
        applique = Copie(db.manuel)
    end
    local presentes = {}
    for _, q in ipairs(journal) do presentes[q.info.questID] = true end

    local actuelles = Suivies()
    NoterChangements(actuelles, presentes)

    local cible, ordre = {}, {}
    local function Ajouter(id)
        if not cible[id] then cible[id] = true; ordre[#ordre + 1] = id end
    end

    if mode == "manuel" then
        -- Retour au suivi habituel.
        for _, q in ipairs(journal) do
            if db.manuel[q.info.questID] then Ajouter(q.info.questID) end
        end
        Poser(cible, ordre, actuelles, presentes)
        db.manuel, db.epinglees, db.ecartees = nil, nil, nil
        applique = nil
        PrevoirTri()
        return
    end

    local filtre = ns.Filtre(mode)
    if not filtre then return end -- position inconnue : on attend le prochain changement de zone

    local focus = ns.Lisible(C_SuperTrack.GetSuperTrackedQuestID())
    -- Priorité si le suivi est plein : épinglées et quête ciblée, puis celles de la zone.
    for _, q in ipairs(journal) do
        local id = q.info.questID
        if not db.ecartees[id] and (db.epinglees[id] or id == focus) then Ajouter(id) end
    end
    local trouve = false
    for _, q in ipairs(journal) do
        local id = q.info.questID
        if not db.ecartees[id] and filtre(q.info, q.enTete) then Ajouter(id); trouve = true end
    end
    -- Rien à faire ici : on garde le suivi habituel plutôt que de vider le suivi.
    if not trouve then
        for _, q in ipairs(journal) do
            local id = q.info.questID
            if db.manuel[id] and not db.ecartees[id] then Ajouter(id) end
        end
    end

    local change = Poser(cible, ordre, actuelles, presentes)
    applique = Suivies()
    if change then PrevoirTri() end
end

local function AFaire()
    return db.mode ~= "manuel" or db.manuel ~= nil or db.enBas
end

local function Appliquer()
    prevu = false
    if ns.MajBouton then ns.MajBouton() end
    if not enMonde or InCombatLockdown() or not QuestUtil.CanRemoveQuestWatch() then return end
    local mode = db.mode
    if mode ~= "manuel" or db.manuel then Filtrer(mode) end
    RangerARendre()
end

function ns.Prevoir()
    if prevu or not db or not enMonde or not AFaire() then return end
    prevu = true
    C_Timer.After(DELAI, Appliquer)
end

function ns.Mode()
    return db and db.mode or "manuel"
end

function ns.ChoisirMode(mode)
    if not db or db.mode == mode then return end
    db.mode = mode
    if ns.MajBouton then ns.MajBouton() end
    ns.Prevoir()
end

function ns.EnBas()
    return db and db.enBas
end

function ns.BasculerEnBas()
    db.enBas = not db.enBas
    ns.Prevoir()
end

function ns.Proches()
    return db and db.proches
end

function ns.BasculerProches()
    db.proches = not db.proches
    if db.proches then PrevoirTri() end
end

local function Oublier(id)
    if not id then return end
    auto[id] = nil
    if applique then applique[id] = nil end
    if db.manuel then db.manuel[id] = nil end
    if db.epinglees then db.epinglees[id], db.ecartees[id] = nil, nil end
end

local function Initialiser()
    SurPlaceDB = SurPlaceDB or {}
    db = SurPlaceDB
    -- v0.2.0 avait aussi "journal" et "donjon", fondus dans "ici".
    if db.mode == "journal" or db.mode == "donjon" then db.mode = "ici" end
    if db.mode ~= "ici" then db.mode = "manuel" end
    if db.proches == nil then db.proches = true end
    db.donjon = nil -- ancienne case à cocher, jamais publiée
    if db.enBas == nil then db.enBas = true end
    db.restaurer = nil -- v0.1.0 : remplacé par la présence de db.manuel
    if db.manuel then
        db.epinglees, db.ecartees = db.epinglees or {}, db.ecartees or {}
    end
end

local evenements = CreateFrame("Frame")
evenements:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local addon = ...
        if addon == NOM then Initialiser() end
        if db and ns.AttacherBouton then ns.AttacherBouton() end
        return
    end
    if not db then return end

    if event == "PLAYER_ENTERING_WORLD" then
        enMonde = true
        SuivreInstance()
        if ns.AttacherBouton then ns.AttacherBouton() end
        if ns.MajBouton then ns.MajBouton() end
    elseif event == "PLAYER_LEAVING_WORLD" then
        enMonde = false
        return
    elseif event == "QUEST_ACCEPTED" or event == "QUEST_WATCH_UPDATE" then
        -- Blizzard suit d'office une quête acceptée ou qui progresse : pas une épingle.
        local a, b = ...
        local id = ns.Lisible(b or a)
        if id then auto[id] = GetTime() end
    elseif event == "QUEST_REMOVED" then
        Oublier(ns.Lisible((...)))
    elseif event == "PLAYER_REGEN_ENABLED" then
        if triEnAttente then PrevoirTri() end
    elseif event == "PLAYER_INSIDE_QUEST_BLOB_STATE_CHANGED" then
        PrevoirTri()
        return
    end
    if event == "ZONE_CHANGED_NEW_AREA" then
        SuivreInstance()
        if ns.MajBouton then ns.MajBouton() end
    end
    if event == "ZONE_CHANGED" or event == "ZONE_CHANGED_INDOORS" then PrevoirTri() end
    ns.Prevoir()
end)

for _, event in ipairs({
    "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "PLAYER_REGEN_ENABLED",
    "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
    "QUEST_LOG_UPDATE", "QUEST_POI_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_WATCH_UPDATE",
    "QUEST_ACCEPTED", "QUEST_REMOVED", "SUPER_TRACKING_CHANGED",
    "PLAYER_INSIDE_QUEST_BLOB_STATE_CHANGED",
}) do
    evenements:RegisterEvent(event)
end
