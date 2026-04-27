local addon = select(2,...);
local config = addon.config;
local event = addon.package;
local pUiMainBar = addon.pUiMainBar;
local unpack = unpack;
local select = select;
local pairs = pairs;
local tinsert = table.insert;
local strupper = strupper;
local _G = getfenv(0);

-- const
local InCombatLockdown = InCombatLockdown;
local GetNumShapeshiftForms = GetNumShapeshiftForms;
local GetShapeshiftFormInfo = GetShapeshiftFormInfo;
local GetShapeshiftFormCooldown = GetShapeshiftFormCooldown;
local CreateFrame = CreateFrame;
local UIParent = UIParent;
local hooksecurefunc = hooksecurefunc;
local RegisterStateDriver = RegisterStateDriver;
local UnregisterStateDriver = UnregisterStateDriver;
local UnitAffectingCombat = UnitAffectingCombat;
local bit_bor = bit and bit.bor or (bit32 and bit32.bor);
local bit_band = bit and bit.band or (bit32 and bit32.band);
local bit_lshift = bit and bit.lshift or (bit32 and bit32.lshift);

local stanceClasses = {
	DEATHKNIGHT = true,
	DRUID = true,
	PALADIN = true,
	PRIEST = true,
	ROGUE = true,
	WARLOCK = true,
	WARRIOR = true,
}

local classMaskIds = {
	DEATHKNIGHT = 6,
	DRUID = 11,
	HUNTER = 3,
	MAGE = 8,
	PALADIN = 2,
	PRIEST = 5,
	ROGUE = 4,
	SHAMAN = 7,
	WARLOCK = 9,
	WARRIOR = 1,
}

local function get_player_classes()
	local playerClasses = {}
	if CustomGetClassMask == nil or bit_band == nil or bit_lshift == nil then
		local _, playerClass = UnitClass('player')
		tinsert(playerClasses, strupper(playerClass))
		return playerClasses
	end

	local mask = CustomGetClassMask()
	for className, classId in pairs(classMaskIds) do
		if bit_band(mask, bit_lshift(1, classId - 1)) > 0 then
			tinsert(playerClasses, className)
		end
	end

	if #playerClasses == 0 then
		local _, playerClass = UnitClass('player')
		tinsert(playerClasses, strupper(playerClass))
	end
	return playerClasses
end

local function has_stance_class()
	for _, className in pairs(get_player_classes()) do
		if stanceClasses[className] then
			return true
		end
	end
	return false
end

local function update_visibility_driver(frame)
	if InCombatLockdown() then
		return
	end

	UnregisterStateDriver(frame, 'visibility')
	if GetNumShapeshiftForms() > 0 or has_stance_class() then
		RegisterStateDriver(frame, 'visibility', 'show')
	else
		RegisterStateDriver(frame, 'visibility', 'hide')
	end
end

-- @param: config number
local offsetX = config.additional.stance.x_position;
local nobar = config.additional.y_position;
local exOffs = config.additional.leftbar_offset;
local exOffs2 = config.additional.rightbar_offset;
local leftOffset, rightOffset = nobar + exOffs, nobar + exOffs2;
local yOffsetByMask = {
	[0] = nobar,
	[1] = rightOffset,
	[2] = leftOffset,
	[3] = leftOffset,
};

local anchor = CreateFrame('Frame', 'pUiStanceHolder', pUiMainBar)
anchor:SetPoint('TOPLEFT', pUiMainBar, 'TOPLEFT', offsetX, nobar)
anchor:SetSize(37, 37)

-- method update position
function anchor:stancebar_update()
	local leftbar = MultiBarBottomLeft:IsShown();
	local rightbar = MultiBarBottomRight:IsShown();
	if not InCombatLockdown() and not UnitAffectingCombat('player') then
		local mask;
		if bit_bor then
			mask = bit_bor(leftbar and 1 or 0, rightbar and 2 or 0);
		else
			mask = (leftbar and 1 or 0) + (rightbar and 2 or 0);
		end
		self:SetPoint('TOPLEFT', pUiMainBar, 'TOPLEFT', offsetX, yOffsetByMask[mask]);
	end
end

event:RegisterEvents(function()
	anchor:stancebar_update();
end,
	'PLAYER_LOGIN','ADDON_LOADED'
);

for _,bar in pairs({MultiBarBottomLeft,MultiBarBottomRight}) do
	if notRequired then return; end
	if InCombatLockdown() and UnitAffectingCombat('player') then return; end
	
	local yOffset = select(5, anchor:GetPoint());
	if (yOffset == nobar) then notRequired = true end
	
	bar:HookScript('OnShow',function()
		if (yOffset ~= nobar) then
			anchor:stancebar_update();
		end
	end);
	bar:HookScript('OnHide',function()
		if (yOffset ~= nobar) then
			anchor:stancebar_update();
		end
	end);
end;

local stancebar = CreateFrame('Frame', 'pUiStanceBar', anchor, 'SecureHandlerStateTemplate')
stancebar:SetAllPoints(anchor)

local function stancebutton_update()
	if not InCombatLockdown() then
		_G.ShapeshiftButton1:SetPoint('BOTTOMLEFT', anchor, 'BOTTOMLEFT', 0, 0)
	end
end

local btnsize = config.additional.size;
local space = config.additional.spacing;
local function stancebutton_position()
	for index=1, NUM_SHAPESHIFT_SLOTS do
		local button = _G['ShapeshiftButton'..index]
		button:ClearAllPoints()
		button:SetParent(stancebar)
		button:SetSize(btnsize, btnsize)
		if index == 1 then
			button:SetPoint('BOTTOMLEFT', anchor, 'BOTTOMLEFT', 0, 0)
		else
			local previous = _G['ShapeshiftButton'..index-1]
			button:SetPoint('LEFT', previous, 'RIGHT', space, 0)
		end
		local _,name = GetShapeshiftFormInfo(index)
		if name then
			button:Show()
		else
			button:Hide()
		end
	end
	update_visibility_driver(stancebar)
	hooksecurefunc('ShapeshiftBar_Update', stancebutton_update)
end

local function stancebutton_updatestate()
	local numForms = GetNumShapeshiftForms()
	local texture, name, isActive, isCastable;
	local button, icon, cooldown;
	local start, duration, enable;
	for index=1, NUM_SHAPESHIFT_SLOTS do
		button = _G['ShapeshiftButton'..index]
		icon = _G['ShapeshiftButton'..index..'Icon']
		if index <= numForms then
			texture, name, isActive, isCastable = GetShapeshiftFormInfo(index)
			icon:SetTexture(texture)
			cooldown = _G['ShapeshiftButton'..index..'Cooldown']
			if texture then
				cooldown:SetAlpha(1)
			else
				cooldown:SetAlpha(0)
			end
			start, duration, enable = GetShapeshiftFormCooldown(index)
			CooldownFrame_SetTimer(cooldown, start, duration, enable)
			if isActive then
				ShapeshiftBarFrame.lastSelected = button:GetID()
				button:SetChecked(1)
			else
				button:SetChecked(0)
			end
			if isCastable then
				icon:SetVertexColor(255/255, 255/255, 255/255)
			else
				icon:SetVertexColor(102/255, 102/255, 102/255)
			end
		end
	end
end

local function stancebutton_setup()
	if InCombatLockdown() then return end
	update_visibility_driver(stancebar)
	for index=1, NUM_SHAPESHIFT_SLOTS do
		local button = _G['ShapeshiftButton'..index]
		local _, name = GetShapeshiftFormInfo(index)
		if name then
			button:Show()
		else
			button:Hide()
		end
	end
	stancebutton_updatestate();
end

local function OnEvent(self,event,...)
	if event == 'PLAYER_LOGIN' then
		stancebutton_position();
	elseif event == 'UPDATE_SHAPESHIFT_FORMS' then
		stancebutton_setup();
	elseif event == 'PLAYER_REGEN_ENABLED' then
		update_visibility_driver(stancebar)
	elseif event == 'PLAYER_ENTERING_WORLD' then
		self:UnregisterEvent('PLAYER_ENTERING_WORLD');
		addon.stancebuttons_template();
	else
		stancebutton_updatestate();
	end
end

stancebar:RegisterEvent('PLAYER_LOGIN');
stancebar:RegisterEvent('PLAYER_ENTERING_WORLD');
stancebar:RegisterEvent('UPDATE_SHAPESHIFT_FORMS');
stancebar:RegisterEvent('PLAYER_REGEN_ENABLED');
stancebar:RegisterEvent('UPDATE_SHAPESHIFT_USABLE');
stancebar:RegisterEvent('UPDATE_SHAPESHIFT_COOLDOWN');
stancebar:RegisterEvent('UPDATE_SHAPESHIFT_FORM');
stancebar:RegisterEvent('ACTIONBAR_PAGE_CHANGED');
stancebar:SetScript('OnEvent', OnEvent);