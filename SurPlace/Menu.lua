--[[ SurPlace — menu
     Le même menu s'ouvre depuis le bouton posé dans l'en-tête du suivi, le menu des réglages
     de la carte des quêtes, /surplace et le raccourci (Échap > Options > Raccourcis > AddOns).
]]

local _, ns = ...

local MODES = {
    { cle = "manuel", nom = "Manuel", court = "Manuel",
      aide = "Le suivi normal : les quêtes que vous avez choisi de suivre." },
    { cle = "ici", nom = "Faisables ici", court = "Ici",
      aide = "Les quêtes de la zone actuelle : rangées sous son nom dans le journal, ou dont un "
          .. "objectif ou le rendu s'y trouve. Dans un donjon ou un raid, celles de l'instance ; "
          .. "choisi d'office en y entrant." },
}
local PAR_CLE = {}
for _, m in ipairs(MODES) do PAR_CLE[m.cle] = m end

local NOTE = "Une quête suivie ou retirée à la main pendant un filtre le reste. "
    .. "Si rien ne correspond, votre suivi habituel reste affiché."

local function EstMode(cle) return ns.Mode() == cle end

local function Remplir(_, racine)
    racine:CreateTitle("SurPlace")
    for _, m in ipairs(MODES) do
        local bouton = racine:CreateRadio(m.nom, EstMode, ns.ChoisirMode, m.cle)
        bouton:SetTooltip(function(infobulle)
            GameTooltip_SetTitle(infobulle, m.nom)
            GameTooltip_AddNormalLine(infobulle, m.aide)
            if m.cle ~= "manuel" then GameTooltip_AddInstructionLine(infobulle, NOTE) end
        end)
    end
    racine:CreateDivider()
    local enBas = racine:CreateCheckbox("Quêtes à rendre en bas", ns.EnBas, ns.BasculerEnBas)
    enBas:SetTooltip(function(infobulle)
        GameTooltip_SetTitle(infobulle, "Quêtes à rendre en bas")
        GameTooltip_AddNormalLine(infobulle, "Descend les quêtes terminées sous celles en cours.")
    end)
    local proches = racine:CreateCheckbox("Les plus proches en haut", ns.Proches, ns.BasculerProches)
    proches:SetTooltip(function(infobulle)
        GameTooltip_SetTitle(infobulle, "Les plus proches en haut")
        GameTooltip_AddNormalLine(infobulle, "Remonte les quêtes les plus proches dans le suivi, "
            .. "à chaque changement de zone et quand vous entrez dans une zone d'objectif.")
    end)
end

local function OuvrirMenu(ancre)
    MenuUtil.CreateContextMenu(ancre or UIParent, Remplir)
end

Menu.ModifyMenu("MENU_QUEST_MAP_FRAME_SETTINGS", function(proprio, racine)
    racine:CreateDivider()
    Remplir(proprio, racine)
end)

-- Bouton dans l'en-tête « Tous les objectifs ». C'est notre propre cadre, posé à côté du bouton
-- de réduction : rien n'est modifié sur les cadres de Blizzard.
local bouton

function ns.MajBouton()
    if not bouton then return end
    bouton:SetText(PAR_CLE[ns.Mode()].court)
    bouton:SetWidth(bouton:GetTextWidth() + 8)
end

function ns.AttacherBouton()
    if bouton or InCombatLockdown() then return end
    local enTete = ObjectiveTrackerFrame and ObjectiveTrackerFrame.Header
    if not enTete or not enTete.MinimizeButton then return end
    bouton = CreateFrame("Button", nil, enTete)
    bouton:SetHeight(18)
    bouton:SetNormalFontObject(GameFontNormalSmall)
    bouton:SetHighlightFontObject(GameFontHighlightSmall)
    bouton:SetPoint("RIGHT", enTete.MinimizeButton, "LEFT", -4, 0)
    bouton:SetScript("OnClick", function(self) OuvrirMenu(self) end)
    bouton:SetScript("OnEnter", function(self)
        local m = PAR_CLE[ns.Mode()]
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip_SetTitle(GameTooltip, "SurPlace : " .. m.nom)
        GameTooltip_AddNormalLine(GameTooltip, m.aide)
        GameTooltip_AddInstructionLine(GameTooltip, "Clic : changer de filtre")
        GameTooltip:Show()
    end)
    bouton:SetScript("OnLeave", GameTooltip_Hide)
    ns.MajBouton()
end

-- Raccourci : passe au filtre suivant.
BINDING_HEADER_SURPLACE = "SurPlace"
BINDING_NAME_SURPLACE_SUIVANT = "Filtre suivant"

function SurPlace_Suivant()
    local actuel, modes = ns.Mode(), MODES
    for i, m in ipairs(modes) do
        if m.cle == actuel then
            local suivant = modes[i % #modes + 1]
            ns.ChoisirMode(suivant.cle)
            ns.Dire("filtre « " .. suivant.nom .. " »")
            return
        end
    end
end

SLASH_SURPLACE1 = "/surplace"
SlashCmdList.SURPLACE = function(texte)
    local cle = strtrim(texte or ""):lower()
    if PAR_CLE[cle] then
        ns.ChoisirMode(cle)
        ns.Dire("filtre « " .. PAR_CLE[cle].nom .. " »")
    elseif cle == "" then
        OuvrirMenu()
    else
        ns.Dire("/surplace [manuel | ici]")
    end
end
