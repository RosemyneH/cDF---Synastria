local addon = select(2,...);
local config = addon.config;
local map = addon._map;
local atlas = addon.SetAtlas;
local shown = addon.SetShown;
local select = select;
local format = string.format;
local _G = _G;
local floor = math.floor;
local GetFramerate = GetFramerate;
local GetNetStats = GetNetStats;

local GameTimeFrame = GameTimeFrame;
local CalendarGetDate = CalendarGetDate;
if (not IsAddOnLoaded('Blizzard_TimeManager')) then
    LoadAddOn('Blizzard_TimeManager')
end

function map:SetCalendarDate()
	if not config.times.calendar then
		GameTimeFrame:Hide()
		return
	end
	
	local _, _, day = CalendarGetDate();
  	-- Ensure day is at least 1 and not 0
	day = max(1, day)
  	local atlasFormat = "ui-hud-calendar-%d-%s"
	
	GameTimeFrame:ClearAllPoints()
	GameTimeFrame:SetSize(21, 19)
	GameTimeFrame:SetPoint('TOPRIGHT', Minimap.BorderTop, 22, -1)
	GameTimeFrame:SetHitRectInsets(0, 0, 0, 0)
	GameTimeFrame:GetFontString():Hide()
	
	local normal, pushed, highlight;
	normal = GameTimeFrame:GetNormalTexture();
	pushed = GameTimeFrame:GetPushedTexture();
	highlight = GameTimeFrame:GetHighlightTexture();
	
	atlas(normal, atlasFormat:format(day, "up"));
	atlas(pushed, atlasFormat:format(day, "down"));
	atlas(highlight, atlasFormat:format(day, "mouseover"));
end

TimeManagerClockButton:GetRegions():Hide()
TimeManagerClockButton:ClearAllPoints()
TimeManagerClockButton:SetWidth(40)
TimeManagerClockButton:SetHeight(18)
TimeManagerClockButton:SetPoint('TOPRIGHT', Minimap.BorderTop)

TimeManagerClockTicker:SetFont(config.assets.font, config.times.clock_font_size)
TimeManagerClockTicker:SetShadowOffset(1.25, -1.25)
TimeManagerClockTicker:SetPoint('TOPRIGHT', TimeManagerClockButton, -10, -2)
shown(TimeManagerClockTicker, config.times.clock)

TimeManagerAlarmFiredTexture:SetTexture(nil)

function map:EnsureFramerateReadout()
	if self._fpsReadout then return end
	local frame = CreateFrame('Frame', 'cDFFPSReadout', UIParent)
	frame:SetSize(80, 24)

	local fps = frame:CreateFontString(nil, 'OVERLAY')
	fps:SetFont(config.assets.font, config.times.clock_font_size)
	fps:SetShadowOffset(1.25, -1.25)
	fps:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', 0, 0)
	fps:SetJustifyH('RIGHT')

	local ms = frame:CreateFontString(nil, 'OVERLAY')
	ms:SetFont(config.assets.font, config.times.clock_font_size)
	ms:SetShadowOffset(1.25, -1.25)
	ms:SetPoint('TOPRIGHT', fps, 'BOTTOMRIGHT', 0, -1)
	ms:SetJustifyH('RIGHT')

	frame.fps = fps
	frame.ms = ms
	self._fpsReadout = frame
end

function map:SetFramerateTrackerPosition()
	self:EnsureFramerateReadout()
	local anchor = Minimap.BorderTop or Minimap
	local fpsLabel = _G.FramerateLabel
	local fpsText = _G.FramerateText
	local frame = self._fpsReadout
	local fpsValue = floor(GetFramerate() + 0.5)
	local _, _, latencyHome = GetNetStats()

	if fpsLabel and fpsLabel.ClearAllPoints and fpsLabel.SetPoint then
		fpsLabel:Hide()
		fpsLabel:SetAlpha(0)
	end

	if fpsText and fpsText ~= fpsLabel and fpsText.ClearAllPoints and fpsText.SetPoint then
		fpsText:Hide()
		fpsText:SetAlpha(0)
	end

	frame:ClearAllPoints()
	frame:SetPoint('TOPRIGHT', anchor, 'BOTTOMRIGHT', 14, -4)
	frame.fps:SetFormattedText('FPS %d', fpsValue)
	frame.ms:SetFormattedText('MS %d', latencyHome or 0)
end

local framerateAnchorGuard = CreateFrame('Frame')
local guardElapsed = 0
framerateAnchorGuard:SetScript('OnUpdate', function(_, elapsed)
	guardElapsed = guardElapsed + elapsed
	if guardElapsed >= 0.5 then
		guardElapsed = 0
		map:SetFramerateTrackerPosition()
	end
end)

if addon.package and addon.package.RegisterEvents then
	addon.package:RegisterEvents(function()
		map:SetFramerateTrackerPosition()
	end,
		'PLAYER_LOGIN',
		'PLAYER_ENTERING_WORLD',
		'CVAR_UPDATE',
		'DISPLAY_SIZE_CHANGED'
	);
else
	local framerateEvents = CreateFrame('Frame')
	framerateEvents:RegisterEvent('PLAYER_LOGIN')
	framerateEvents:RegisterEvent('PLAYER_ENTERING_WORLD')
	framerateEvents:RegisterEvent('CVAR_UPDATE')
	framerateEvents:RegisterEvent('DISPLAY_SIZE_CHANGED')
	framerateEvents:SetScript('OnEvent', function()
		map:SetFramerateTrackerPosition()
	end)
end

-- local TimeDate = CreateFrame('Frame')
-- TimeDate:RegisterEvent('PLAYER_LOGIN')
-- TimeDate:SetScript('OnEvent', map.GameTimeFrame_SetCalendarDate)