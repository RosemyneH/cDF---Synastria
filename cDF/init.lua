local addon = select(2,...);
local config = addon.config;
local map = addon._map;
local skin = addon.SetSkin;
local select = select;
local pairs = pairs;
local _G = _G;
local bit_band = bit and bit.band or (bit32 and bit32.band);
local bit_bor = bit and bit.bor or (bit32 and bit32.bor);
local function bor(a, b)
	if bit_bor then
		return bit_bor(a, b);
	end
	return a + b;
end
local function hasMask(mask, flag)
	if bit_band then
		return bit_band(mask, flag) ~= 0;
	end
	return (mask % (flag + flag)) >= flag;
end

local EVENT_MASK = {
	PLAYER_LOGIN = 1,
	PLAYER_ENTERING_WORLD = 2,
	CALENDAR_UPDATE_PENDING_INVITES = 4,
	UNIT_AURA = 8,
};

local UNIT_MASK = {
	player = 1,
};

function map:OnEvent(event, ...)
	local eventMask = EVENT_MASK[event];
	if not eventMask then return; end

	if hasMask(eventMask, EVENT_MASK.PLAYER_LOGIN) then
		if config.map.skin_button then
			for index=1, Minimap:GetNumChildren() do
				skin(select(index, Minimap:GetChildren()))
			end
		end
	elseif hasMask(eventMask, bor(EVENT_MASK.CALENDAR_UPDATE_PENDING_INVITES, EVENT_MASK.PLAYER_ENTERING_WORLD)) then
		self:SetCalendarDate()
		self:RefreshCollapseExpandButtonState(BUFF_ACTUAL_DISPLAY)
	elseif hasMask(eventMask, EVENT_MASK.UNIT_AURA) then
		local unit = ...
		local unitMask = UNIT_MASK[unit];
		if not unitMask or not hasMask(unitMask, UNIT_MASK.player) then
			return;
		end
		self:RefreshCollapseExpandButtonState(BUFF_ACTUAL_DISPLAY)
	end
end

function map:init()
	self:RegisterEvent('PLAYER_LOGIN')
	self:RegisterEvent('UNIT_AURA')
	self:RegisterEvent('PLAYER_ENTERING_WORLD')
	self:RegisterEvent('ZONE_CHANGED_NEW_AREA')
	self:RegisterEvent('CALENDAR_UPDATE_PENDING_INVITES')
	self:SetScript('OnEvent', self.OnEvent)
end
map:init()