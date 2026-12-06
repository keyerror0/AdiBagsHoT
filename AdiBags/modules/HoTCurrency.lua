--[[
AdiBags - Adirelle's bag addon.
HoT currency display: shows Hour of Twilight currencies instead of gold.
--]]

local addonName, addon = ...

--<GLOBALS
local _G = _G
local CreateFrame = _G.CreateFrame
local GameTooltip = _G.GameTooltip
local GetItemCount = _G.GetItemCount
local GetItemInfo = _G.GetItemInfo
local ipairs = _G.ipairs
local math_ceil = _G.math.ceil
local pairs = _G.pairs
local tostring = _G.tostring
--GLOBALS>

local mod = addon:NewModule('HoTCurrency', 'AceEvent-3.0', 'AceBucket-3.0')
mod.uiName = "HoT Currencies"
mod.uiDesc = "Display Hour of Twilight currencies at the bottom right of the backpack."

local ICON_SIZE = 16
local ICON_TEXT_GAP = 2
local CURRENCY_GAP = 10
local QUESTION_MARK = [[Interface\Icons\INV_Misc_QuestionMark]]

-- HoT currencies are items, not money. The order here is the display order,
-- left to right; the backpack shows this list from right to left.
local CURRENCIES = {
	{ id = 59996, name = "Fabled Shard" },
	{ id = 59989, name = "Fabled Gemstone" },
	{ id = 60000, name = "Majestic Shard" },
	{ id = 59988, name = "Majestic Gemstone" },
	{ id = 59999, name = "Exceptional Shard" },
	{ id = 59987, name = "Exceptional Gemstone" },
	{ id = 59998, name = "Curious Shard" },
	{ id = 59986, name = "Curious Gemstone" },
	{ id = 59992, name = "Raw Power Gem" },
	{ id = 59991, name = "Power Gem Shards" },
	{ id = 59995, name = "Bundle of Scrap" },
	{ id = 59997, name = "Salvaged Scraps" },
	{ id = 61002, name = "Emblem of Victory" },
}

function mod:OnInitialize()
	self.db = addon.db:RegisterNamespace(self.moduleName, {
		profile = {
			shown = {
				["59996"] = true,
				["59989"] = true,
				["60000"] = true,
				["59988"] = true,
				["59999"] = true,
				["59987"] = true,
				["59998"] = true,
				["59986"] = true,
				["59992"] = true,
				["59991"] = true,
				["59995"] = true,
				["59997"] = true,
				["61002"] = true,
			},
		},
	})
end

function mod:OnEnable()
	addon:HookBagFrameCreation(self, 'OnBagFrameCreated')
	self:RegisterEvent('PLAYER_ENTERING_WORLD', 'Update')
	self:RegisterBucketEvent('BAG_UPDATE', 0.2, 'Update')
	-- item icons/links arrive after login on a fresh cache
	self:RegisterBucketEvent('GET_ITEM_INFO_RECEIVED', 0.5, 'Update')
	if self.widget then
		self.widget:Show()
	end
	self:Update()
end

function mod:OnDisable()
	if self.widget then
		self.widget:Hide()
	end
end

function mod:OnBagFrameCreated(bag)
	if bag.bagName ~= "Backpack" then return end
	local frame = bag:GetFrame()
	self.widget = CreateFrame("Frame", addonName.."HoTCurrencyFrame", frame)
	self.widget:SetHeight(ICON_SIZE)
	self.entries = {}
	-- HoT: replace the removed money frame at the bottom right of the backpack
	frame:AddBottomWidget(self.widget, "RIGHT", 50, nil, 0, 0)
	self.widget:HookScript("OnHide", function() GameTooltip:Hide() end)
	self:Update()
end

local function ShowCurrencyTooltip(entry, itemId)
	GameTooltip:SetOwner(entry, "ANCHOR_TOP")
	local _, link = GetItemInfo(itemId)
	GameTooltip:SetHyperlink(link or ("item:"..itemId))
	GameTooltip:Show()
end

function mod:GetEntry(currency)
	local entry = self.entries[currency.id]
	if entry then return entry end
	entry = CreateFrame("Frame", nil, self.widget)
	entry:SetHeight(ICON_SIZE)
	entry.icon = entry:CreateTexture(nil, "ARTWORK")
	entry.icon:SetSize(ICON_SIZE, ICON_SIZE)
	entry.icon:SetPoint("LEFT", entry, "LEFT", 0, 0)
	entry.count = entry:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	entry.count:SetPoint("LEFT", entry.icon, "RIGHT", ICON_TEXT_GAP, 0)
	entry:EnableMouse(true)
	entry:SetScript("OnEnter", function(self) ShowCurrencyTooltip(self, currency.id) end)
	entry:SetScript("OnLeave", function() GameTooltip:Hide() end)
	self.entries[currency.id] = entry
	return entry
end

function mod:Update()
	if not self.widget then return end

	local shown = {}
	for _, currency in ipairs(CURRENCIES) do
		if self.db.profile.shown[tostring(currency.id)] then
			shown[#shown + 1] = currency
		end
	end

	local total = 0
	for i = #shown, 1, -1 do
		local currency = shown[i]
		local entry = self:GetEntry(currency)
		local count = GetItemCount(currency.id, true) or 0
		local _, _, _, _, _, _, _, _, _, icon = GetItemInfo(currency.id)
		entry.icon:SetTexture(icon or QUESTION_MARK)
		entry.count:SetText(count)
		local width = ICON_SIZE + ICON_TEXT_GAP + math_ceil(entry.count:GetStringWidth())
		entry:SetWidth(width)
		entry:ClearAllPoints()
		entry:SetPoint("RIGHT", self.widget, "RIGHT", -total, 0)
		entry:Show()
		total = total + width + CURRENCY_GAP
	end

	-- hide entries that are no longer selected
	for itemId, entry in pairs(self.entries) do
		local selected = false
		for _, currency in ipairs(shown) do
			if currency.id == itemId then selected = true break end
		end
		if not selected then entry:Hide() end
	end

	if total > 0 then
		total = total - CURRENCY_GAP
		self.widget:SetWidth(total)
		self.widget:SetHeight(ICON_SIZE)
		self.widget:Show()
	else
		self.widget:Hide()
	end
end

function mod:GetOptions()
	local function GetValueList()
		local values = {}
		for _, currency in ipairs(CURRENCIES) do
			local name = GetItemInfo(currency.id) or currency.name
			values[tostring(currency.id)] = name
		end
		return values
	end

	return {
		shown = {
			name = "Currencies to show",
			desc = "Choose which Hour of Twilight currencies are shown at the bottom right of the backpack.",
			type = 'multiselect',
			order = 10,
			width = 'double',
			values = GetValueList,
			set = function(info, ...)
				info.handler:Set(info, ...)
				mod:Update()
			end,
		},
	}, addon:GetOptionHandler(self)
end
