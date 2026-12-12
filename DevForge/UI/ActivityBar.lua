local _, DF = ...

DF.UI = DF.UI or {}
DF.UI.ActivityBar = {}

local ActivityBar = DF.UI.ActivityBar

-- Module -> icon mapping, grouped
-- Single atlas entries use desaturation for active/inactive states
-- fileID entries use desaturation + vertex color dimming
local MODULE_ICONS = {
    -- Code: writing & running
    { name = "Console",        atlas = "Crosshair_repairnpc_32",    group = "code",
      fallbacks = { { file = 134327, crop = true } } }, -- INV_Scroll_02
    { name = "SnippetEditor",  atlas = "Crosshair_Repair_32",       group = "code",
      fallbacks = { { file = 133741, crop = true } } }, -- INV_Misc_Book_09
    { name = "MacroEditor",    fileID = 136377,                      group = "code" },
    -- Inspect: looking at things
    { name = "Inspector",      atlas = "Crosshair_Inspect_32",      group = "inspect",
      fallbacks = { { file = 134442, crop = true } } }, -- INV_Misc_Spyglass_03
    { name = "TableViewer",    atlasOn = "common-icon-visual", atlasOff = "common-icon-visual-disabled", group = "inspect",
      fallbacks = { { file = "Interface\\Icons\\INV_Misc_Note_01", crop = true } } },
    { name = "TextureBrowser", atlas = "Crosshair_Transmogrify_32", group = "inspect",
      fallbacks = { { file = 132319, crop = true } } }, -- Ability_Spy
    { name = "SoundBrowser",  atlas = "common-icon-sound-pressed",  group = "inspect",
      fallbacks = { { atlas = "voicechat-icon-speaker" }, { atlas = "chatframe-button-icon-speaker-on" },
                    { file = "Interface\\Common\\VoiceChat-Speaker" } } },
    -- Reference: browsing data
    { name = "APIBrowser",     atlas = "crosshair_speak_32",        group = "reference",
      fallbacks = { { file = 133739, crop = true } } }, -- INV_Misc_Book_07
    { name = "CVarViewer",     atlas = "Adventure-Mission-Silver-Dragon", group = "reference",
      fallbacks = { { file = 136243, crop = true } } }, -- Trade_Engineering
    { name = "EventMonitor",   atlas = "Crosshair_mail_32",         group = "reference",
      fallbacks = { { file = 136048, crop = true } } }, -- Spell_Nature_Lightning
    -- Diagnostics
    { name = "ErrorHandler",   atlas = "crosshair_crosshairs_32",   group = "diag",
      fallbacks = { { file = 136168, crop = true } } }, -- Spell_Fire_SealOfFire
    { name = "Performance",    atlas = "crosshair_track_32",        group = "diag",
      fallbacks = { { file = 134377, crop = true } } }, -- INV_Misc_PocketWatch_02
}

-- SetAtlas() silently draws nothing for an unknown atlas (it does not error),
-- and not every client ships every atlas: WoW Forever lacks the common-icon-*
-- set. Resolve each icon up front: keep the preferred atlas when the client
-- has it, otherwise take the first fallback that exists. A plain texture file
-- is last in each list and is taken unconditionally.
local function AtlasExists(name)
    if not name then return false end
    if not (C_Texture and C_Texture.GetAtlasInfo) then return true end
    local ok, info = pcall(C_Texture.GetAtlasInfo, name)
    return ok and info ~= nil
end

local function ResolveIcon(def)
    if def.fileID then return def end
    if def.atlas then
        if AtlasExists(def.atlas) then return def end
    elseif AtlasExists(def.atlasOn) and AtlasExists(def.atlasOff) then
        return def
    end
    for _, fb in ipairs(def.fallbacks or {}) do
        if fb.file then
            return { name = def.name, group = def.group, fileID = fb.file, crop = fb.crop }
        elseif AtlasExists(fb.atlas) then
            return { name = def.name, group = def.group, atlas = fb.atlas }
        end
    end
    return def
end

function ActivityBar:Create(parent)
    local L = DF.Layout

    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    frame:SetWidth(L.activityBarWidth)
    frame:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    })
    frame:SetBackdropColor(unpack(DF.Colors.activityBg))

    local bar = {
        frame = frame,
        buttons = {},   -- name -> button data
        ordered = {},   -- ordered list of button data
        active = nil,
    }

    -- Build buttons
    local yOffset = -4
    local lastGroup = nil

    for _, rawDef in ipairs(MODULE_ICONS) do
        local def = ResolveIcon(rawDef)
        -- Add divider line between groups
        if lastGroup and def.group ~= lastGroup then
            yOffset = yOffset - L.activityGroupGap
            local divider = frame:CreateTexture(nil, "ARTWORK")
            divider:SetHeight(1)
            divider:SetPoint("LEFT", 8, 0)
            divider:SetPoint("RIGHT", -8, 0)
            divider:SetPoint("TOP", 0, yOffset)
            divider:SetColorTexture(0.3, 0.3, 0.3, 0.5)
            yOffset = yOffset - L.activityGroupGap
        end
        lastGroup = def.group

        local btn = CreateFrame("Button", nil, frame)
        btn:RegisterForClicks("LeftButtonUp")
        btn:SetSize(L.activityBarWidth, L.activityBtnHeight)
        btn:SetPoint("TOPLEFT", 0, yOffset)

        -- Active indicator (left accent bar)
        local accent = btn:CreateTexture(nil, "OVERLAY")
        accent:SetSize(2, L.activityBtnHeight)
        accent:SetPoint("LEFT", 0, 0)
        accent:SetColorTexture(unpack(DF.Colors.activityActive))
        accent:Hide()

        -- Icon (uses inactive atlas/texture by default, swapped to active on selection)
        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetSize(L.activityIconSize, L.activityIconSize)
        icon:SetPoint("CENTER", 1, 0) -- offset 1px right to account for accent bar
        if def.fileID then
            icon:SetTexture(def.fileID)
            if def.crop then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
            icon:SetDesaturated(true)
            icon:SetVertexColor(0.6, 0.6, 0.6)
        elseif def.atlas then
            local atlasOk = pcall(function() icon:SetAtlas(def.atlas) end)
            if atlasOk then
                icon:SetDesaturated(true)
                icon:SetVertexColor(0.6, 0.6, 0.6)
            else
                icon:SetColorTexture(0.3, 0.3, 0.3, 0.8)
            end
        else
            local atlasOk = pcall(function() icon:SetAtlas(def.atlasOff) end)
            if not atlasOk then
                icon:SetColorTexture(0.3, 0.3, 0.3, 0.8)
            end
        end

        -- Hover highlight
        local hl = btn:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(0.25, 0.25, 0.28, 0.6)

        -- Badge (error/event count)
        local badge = CreateFrame("Frame", nil, btn)
        badge:SetSize(16, 12)
        badge:SetPoint("TOPRIGHT", -2, -2)
        badge:SetFrameLevel(btn:GetFrameLevel() + 2)
        badge:Hide()

        local badgeBg = badge:CreateTexture(nil, "BACKGROUND")
        badgeBg:SetAllPoints()
        badgeBg:SetColorTexture(unpack(DF.Colors.badgeBg))

        local badgeText = badge:CreateFontString(nil, "OVERLAY")
        badgeText:SetFont(DF.Fonts.ui, 9, "OUTLINE")
        badgeText:SetPoint("CENTER", 0, 0)
        badgeText:SetTextColor(unpack(DF.Colors.badgeText))

        -- Tooltip
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local label = DF.ModuleSystem:GetTabLabel(def.name)
            GameTooltip:SetText(label, 1, 1, 1)
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        -- Click
        btn:SetScript("OnClick", function()
            DF.ModuleSystem:Activate(def.name)
        end)

        local entry = {
            name = def.name,
            btn = btn,
            accent = accent,
            icon = icon,
            fileID = def.fileID,
            atlas = def.atlas,
            atlasOff = def.atlasOff,
            atlasOn = def.atlasOn,
            badge = badge,
            badgeText = badgeText,
        }

        bar.buttons[def.name] = entry
        bar.ordered[#bar.ordered + 1] = entry

        yOffset = yOffset - L.activityBtnHeight
    end

    function bar:SetActive(moduleName)
        bar.active = moduleName
        for _, entry in ipairs(bar.ordered) do
            if entry.name == moduleName then
                entry.accent:Show()
                if entry.fileID or entry.atlas then
                    entry.icon:SetDesaturated(false)
                    entry.icon:SetVertexColor(1, 1, 1)
                else
                    pcall(function() entry.icon:SetAtlas(entry.atlasOn) end)
                end
            else
                entry.accent:Hide()
                if entry.fileID or entry.atlas then
                    entry.icon:SetDesaturated(true)
                    entry.icon:SetVertexColor(0.6, 0.6, 0.6)
                else
                    pcall(function() entry.icon:SetAtlas(entry.atlasOff) end)
                end
            end
        end
    end

    function bar:SetBadge(moduleName, count)
        local entry = bar.buttons[moduleName]
        if not entry then return end
        if count and count > 0 then
            entry.badgeText:SetText(count > 99 and "99+" or tostring(count))
            entry.badge:Show()
        else
            entry.badge:Hide()
        end
    end

    -- Listen for module activation
    DF.EventBus:On("DF_MODULE_ACTIVATED", function(name)
        bar:SetActive(name)
    end, bar)

    return bar
end
