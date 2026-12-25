--!strict
-- DynamicFPS-VI v0.6.4 (`scripts/dynamic_fps_vi.luau`)
-- Full in-game dynamic FPS stabilizer for VISE (Luau).
-- Controls crowd/traffic density (50%..100%), far_clip (500..5000),
-- lod_mult (0.30..1.00), grass, and indirect lighting using the calibrated
-- fast-cut / slow-ramp-up algorithm (target 31 FPS, tolerance 2).
-- Cut order as the level drops: far_clip (100..35), then LOD (80..15),
-- and crowd/traffic last (15..0), when both others are at their minimum.
-- The "Low-end PC" profile uses its own limits (see PROFILES) and the same order.

local UI = require("ui_kit")
-- Hotkeys, both changed in the mod menu. Only keys with no VODKA or VISE shortcut are listed.
local FREE_KEYS = { "F1", "F3", "PAUSE", "B", "M", "P", "T", "Y", "Z" }
local hud_key: string = "F1"
local menu_key: string = "F3"
UI.mods_key = menu_key
-- No controller shortcut for the Mods menu: LB + RB is easy to press while playing.
UI.mods_pad = {}

local CFG = {
	enabled = true,
	target_fps = 31,
	tolerance = 2,
	pop_min = 0.50,
	far_min = 500.0,
	far_max = 5000.0,
	detail_min = 0.30,
	-- Level (0..100) where each item starts to drop (hi) and hits its minimum (lo).
	far_hi = 100.0,
	far_lo = 35.0,
	detail_hi = 80.0,
	detail_lo = 15.0,
	pop_hi = 15.0,
	tick_s = 0.5,
	log_interval_s = 5.0,
	window_s = 4.0,
	stable_s = 6.0,
	wait_up_s = 3.0,
	wait_down_s = 1.0,
	-- Drops are judged on a short window, rises on the long one.
	fast_samples = 3,
	step_up = 2,
	step_up_max = 4,
	cut_min = 4,
	cut_double_fps = 1.5,
	cut_max = 30,
	low_hold_s = 2.0,
	low_hold_severe_s = 1.0,
	severe_deficit = 2.0,
}

type Profile = {
	id: string,
	label: string,
	target_fps: number,
	start_level: number,
	pop_min: number,
	far_min: number,
	far_max: number,
	detail_min: number,
	far_lo: number,
	detail_hi: number,
	detail_lo: number,
	pop_hi: number,
}

local PROFILES: { Profile } = {
	{
		id = "standard", label = "Standard", target_fps = 31, start_level = 47.0,
		pop_min = 0.50, far_min = 500.0, far_max = 5000.0, detail_min = 0.30,
		far_lo = 35.0, detail_hi = 80.0, detail_lo = 15.0, pop_hi = 15.0,
	},
	{
		-- Crowd range is wider here (10%..100%), so it gets more levels to avoid big jumps.
		id = "low_end", label = "Low-end PC", target_fps = 27, start_level = 15.0,
		pop_min = 0.10, far_min = 50.0, far_max = 250.0, detail_min = 0.05,
		far_lo = 45.0, detail_hi = 85.0, detail_lo = 30.0, pop_hi = 30.0,
	},
}

local function store_get(key: string): any
	if vise and vise.storage and vise.storage.get then
		local ok, v = pcall(vise.storage.get, key)
		if ok then
			return v
		end
	end
	return nil
end

local function store_set(key: string, value: any)
	if vise and vise.storage and vise.storage.set then
		pcall(vise.storage.set, key, value)
	end
end

local function saved_key(id: string, default: string): string
	local v = store_get("dynamic_fps_vi_" .. id)
	return if type(v) == "string" and table.find(FREE_KEYS, v) then v else default
end
hud_key = saved_key("hud_key", hud_key)
menu_key = saved_key("menu_key", menu_key)
if hud_key == menu_key then
	hud_key = "F1"
	menu_key = "F3"
end
-- The kit reads UI.mods_key only once, so the current key is passed on every check.
local kit_combo = UI.input.combo
UI.input.combo = function(id: string, key: string?, pad: { string }?): boolean
	return kit_combo(id, if id == "mods" then menu_key else key, pad)
end

local profile_index = 1
local function load_profile(index: number)
	local p = PROFILES[index]
	profile_index = index
	CFG.pop_min, CFG.far_min, CFG.far_max, CFG.detail_min = p.pop_min, p.far_min, p.far_max, p.detail_min
	CFG.far_lo, CFG.detail_hi, CFG.detail_lo, CFG.pop_hi = p.far_lo, p.detail_hi, p.detail_lo, p.pop_hi
	local saved = store_get("dynamic_fps_vi_target_" .. p.id)
	CFG.target_fps = if type(saved) == "number" then math.clamp(saved, 25, 60) else p.target_fps
end

local saved_profile = store_get("dynamic_fps_vi_profile")
for i, p in ipairs(PROFILES) do
	if p.id == saved_profile then
		profile_index = i
	end
end
load_profile(profile_index)

type TcVar = {
	name: string,
	hash: number,
	low: number,
	def: number,
	fixed: boolean?,
}

local function joaat(name: string): number
	if vise and type(vise.joaat) == "function" then
		return vise.joaat(name)
	end
	return 0
end

local TC_VARS: { TcVar } = {
	{ name = "far_clip", hash = 0, low = CFG.far_min, def = CFG.far_max },
	{ name = "lod_mult", hash = 0, low = CFG.detail_min, def = 1.0 },
	{ name = "lod_mult_grass", hash = 0, low = 0.0, def = 1.0 },
	{ name = "indirect_light_opt_probe_gather_rate", hash = 0, low = 0.5, def = 1.0 },
	{ name = "indirect_light_opt_probe_shading_rate", hash = 0, low = 0.5, def = 1.0 },
	{ name = "indirect_light_opt_reflection_ray_budget", hash = 0, low = 0.5, def = 1.0 },
	{ name = "indirect_light_opt_reflection_ray_budget_alpha", hash = 0, low = 0.5, def = 1.0 },
	{ name = "indirect_light_opt_reflection_ray_budget_water", hash = 0, low = 0.5, def = 1.0 },
	{ name = "lod_mult_vehicle", hash = 0, low = 0.5, def = 1.0 },
	{ name = "light_shadow_ped_lod_scale", hash = 0, low = 0.5, def = 1.0 },
	{ name = "indirect_light_opt_vehicle_bvh_lod_mult", hash = 0, low = 0.5, def = 1.0 },
	{ name = "indirect_light_opt_ped_bvh_lod_mult", hash = 0, low = 0.5, def = 1.0 },
	{ name = "lod_mult_hd", hash = 0, low = 0.5, def = 1.0 },
	{ name = "lod_mult_orphanhd", hash = 0, low = 0.5, def = 1.0 },
	{ name = "lod_mult_lod", hash = 0, low = 0.5, def = 1.0 },
	{ name = "lod_mult_environment_lod", hash = 0, low = 0.5, def = 1.0 },
	{ name = "lod_mult_terrain_lod", hash = 0, low = 0.5, def = 1.0 },
	{ name = "lod_mult_batch_lod", hash = 0, low = 0.5, def = 1.0 },
	-- Fixed visual choices from calibrated preset
	{ name = "reflection_ssr_opaque_enabled", hash = 0, low = 0.0, def = 0.0, fixed = true },
	{ name = "postfx_intensity_bloom", hash = 0, low = 0.0, def = 0.0, fixed = true },
	{ name = "postfx_lens_flares_intensity", hash = 0, low = 0.0, def = 0.0, fixed = true },
	{ name = "chrom_aberration_coeff", hash = 0, low = 0.0, def = 0.0, fixed = true },
	{ name = "chrom_aberration_coeff2", hash = 0, low = 0.0, def = 0.0, fixed = true },
}

for _, v in ipairs(TC_VARS) do
	v.hash = joaat(v.name)
end

-- Standard starts near far_clip 765 / LOD 0.64, with full crowd and traffic.
local level = PROFILES[profile_index].start_level
local samples: { number } = {}
local max_samples = math.max(1, math.floor(CFG.window_s / CFG.tick_s + 0.5))
local accum_s = 0.0
local cooldown_s = 0.0
local fast: { number } = {}
local stable_accum_s = 0.0
local up_streak = 0
local low_accum_s = 0.0
local frame_count = 0
local last_med_fps = 0.0
local current_mult = 1.0
local current_far = 750.0
local current_detail = CFG.detail_min
local tc_applied_ok = 0
local initial_tc_applied = false
local log_elapsed_s = 0.0
local last_level_change_s = 0.0
local total_ticks = 0
local last_log_s = 0.0
local function debug_log(msg: string)
	if vise and type(vise.log) == "function" then pcall(vise.log, "[DynamicFPS-VI] " .. msg) end
end

local function median(list: { number }): number
	if #list == 0 then
		return CFG.target_fps
	end
	local copy = table.clone(list)
	table.sort(copy)
	local mid = math.floor(#copy / 2) + 1
	return copy[mid]
end

local function apply_density_this_frame(mult: number)
	if not (vise and vise.native and vise.native.call) then
		return
	end
	pcall(vise.native.call, "PED::SET_PED_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", mult)
	pcall(vise.native.call, "PED::SET_SCENARIO_PED_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", mult)
	pcall(vise.native.call, "VEHICLE::SET_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", mult)
	pcall(vise.native.call, "VEHICLE::SET_RANDOM_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", mult)
	pcall(vise.native.call, "VEHICLE::SET_PARKED_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", mult)
end

local function apply_timecycle_level()
	if not (vise and vise.native and vise.native.call) then
		return
	end
	current_mult = CFG.pop_min + (1.0 - CFG.pop_min) * math.clamp(level / CFG.pop_hi, 0.0, 1.0)
	local t1 = math.clamp((level - CFG.far_lo) / (CFG.far_hi - CFG.far_lo), 0.0, 1.0)
	local t2 = math.clamp((level - CFG.detail_lo) / (CFG.detail_hi - CFG.detail_lo), 0.0, 1.0)

	current_far = CFG.far_min * ((CFG.far_max / CFG.far_min) ^ t1)
	current_detail = CFG.detail_min + (1.0 - CFG.detail_min) * t2

	local ok_count = 0
	for _, v in ipairs(TC_VARS) do
		if v.hash ~= 0 then
			local val: number
			if v.name == "far_clip" then
				val = current_far
			elseif v.name == "lod_mult" then
				val = current_detail
			elseif v.fixed then
				val = v.low
			else
				val = v.low + (v.def - v.low) * t2
			end
			local ok, res = pcall(vise.native.call, "VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", v.hash, val)
			if ok and res == true then
				ok_count += 1
			end
		end
	end
	tc_applied_ok = ok_count
end

local function clear_timecycle_overrides()
	if not (vise and vise.native and vise.native.call) then
		return
	end
	for _, v in ipairs(TC_VARS) do
		if v.hash ~= 0 then
			pcall(vise.native.call, "VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", v.hash)
		end
	end
	tc_applied_ok = 0
end

local function step_controller(dt_tick: number, inst_fps: number)
	table.insert(samples, inst_fps)
	if #samples > max_samples then
		table.remove(samples, 1)
	end
	last_med_fps = median(samples)
	table.insert(fast, inst_fps)
	if #fast > CFG.fast_samples then
		table.remove(fast, 1)
	end
	local fast_fps = median(fast)

	if cooldown_s > 0 then
		-- Readings taken while the last change settles do not count.
		table.clear(fast)
		cooldown_s = math.max(0.0, cooldown_s - dt_tick)
		return
	end

	local low_limit = CFG.target_fps - CFG.tolerance
	if fast_fps < low_limit then
		local deficit = low_limit - fast_fps
		stable_accum_s = 0.0
		-- A short stutter that already ended must not trigger a cut.
		if inst_fps >= low_limit then
			return
		end
		low_accum_s += dt_tick
		local hold = if deficit >= CFG.severe_deficit then CFG.low_hold_severe_s else CFG.low_hold_s
		if low_accum_s < hold then
			return
		end
		low_accum_s = 0.0
		local cut = CFG.cut_min * (2 ^ (deficit / CFG.cut_double_fps))
		cut = math.clamp(cut, CFG.cut_min, CFG.cut_max)
		local old_level = level
		-- One cut never jumps past the far_clip/LOD minimum: crowd only drops if that was not enough.
		local floor = if level > CFG.pop_hi then CFG.pop_hi else 0.0
		level = math.max(floor, level - cut)
		last_level_change_s = log_elapsed_s
		debug_log(string.format("CUT fps=%.2f fast=%.2f deficit=%.2f cut=%.2f level=%.2f->%.2f far=%.1f lod=%.3f pop=%.1f%%", inst_fps, fast_fps, deficit, cut, old_level, level, current_far, current_detail, current_mult * 100))
		up_streak = 0
		stable_accum_s = 0.0
		cooldown_s = CFG.wait_down_s
		apply_timecycle_level()
	elseif last_med_fps >= (CFG.target_fps - 1) and inst_fps >= low_limit then
		low_accum_s = 0.0
		stable_accum_s += dt_tick
		if stable_accum_s >= CFG.stable_s and level < 100.0 then
			up_streak += 1
			local gain = math.min(CFG.step_up_max, CFG.step_up * (2 ^ (up_streak - 1)))
			local old_level = level
			level = math.min(100.0, level + gain)
			last_level_change_s = log_elapsed_s
			debug_log(string.format("RISE fps=%.2f median=%.2f gain=%.2f level=%.2f->%.2f far=%.1f lod=%.3f pop=%.1f%% streak=%d", inst_fps, last_med_fps, gain, old_level, level, current_far, current_detail, current_mult * 100, up_streak))
			stable_accum_s = 0.0
			cooldown_s = CFG.wait_up_s
			apply_timecycle_level()
		end
	else
		low_accum_s = 0.0
		stable_accum_s = 0.0
	end
end


-- Live on-screen HUD (always visible until hidden; hud_key toggles it).
local C = UI.look.colors
local HUD_REFRESH_S = 0.25
local hud_visible = true
local hud_accum_s = HUD_REFRESH_S
local hud_inst_fps = 0.0
if vise and vise.storage and vise.storage.get then
	local ok_v, v = pcall(vise.storage.get, "dynamic_fps_vi_hud")
	if ok_v and type(v) == "boolean" then
		hud_visible = v
	end
end

local hud_panel = UI.panel({
	title = if profile_index == 2 then "DynFPS Low" else "DynFPS",
	value = "-- fps",
	anchor = "top_left",
	width = 380,
	lines = { "med --", "--", "far --", "pop --", "adjust --" },
	meter = { 0, "Quality", "0%" },
})
if not hud_visible then
	hud_panel:hide()
end

local function refresh_hud()
	if not hud_visible then
		return
	end
	local color = C.text
	if last_med_fps < CFG.target_fps - CFG.tolerance then
		color = C.pink
	elseif cooldown_s > 0 or stable_accum_s > 0 then
		color = { 255, 206, 86, 1 }
	end
	local state = "holding"
	if not CFG.enabled then
		state = "OFF"
	elseif last_med_fps < CFG.target_fps - CFG.tolerance then
		state = string.format("low %.1fs", low_accum_s)
	elseif level >= 100.0 then
		state = "max quality"
	elseif last_med_fps >= (CFG.target_fps - 1) then
		state = string.format("rising in %.1fs", math.max(0.0, CFG.stable_s - stable_accum_s))
	end
	hud_panel:set({
		title = if profile_index == 2 then "DynFPS Low" else "DynFPS",
		value = string.format("%.1f fps", hud_inst_fps),
		lines = {
			{ string.format("med %.1f / %d", last_med_fps, CFG.target_fps), color },
			{ state, color },
			string.format("far %.0fm LOD %.2f", current_far, current_detail),
			string.format("pop %.0f%% tc %d/%d", current_mult * 100, tc_applied_ok, #TC_VARS),
			string.format("adjust %.0fs ago", log_elapsed_s - last_level_change_s),
		},
		accent = color,
		meter = { level / 100.0, "Quality", string.format("%.0f%%", level) },
	})
end

local function set_hud_visible(on: boolean)
	hud_visible = on
	if on then
		hud_panel:show()
		hud_accum_s = HUD_REFRESH_S
	else
		hud_panel:hide()
	end
	if vise and vise.storage and vise.storage.set then
		pcall(vise.storage.set, "dynamic_fps_vi_hud", on)
	end
end

local target_row = UI.slider("Target FPS", { min = 25, max = 60, step = 1, value = CFG.target_fps }, function(v: number)
	CFG.target_fps = math.floor(v + 0.5)
	store_set("dynamic_fps_vi_target_" .. PROFILES[profile_index].id, CFG.target_fps)
end)

local function select_profile(index: number)
	if index == profile_index or not PROFILES[index] then
		return
	end
	load_profile(index)
	store_set("dynamic_fps_vi_profile", PROFILES[index].id)
	target_row.value = CFG.target_fps
	-- Restart the controller: old readings belong to the other profile.
	level = PROFILES[index].start_level
	table.clear(samples)
	table.clear(fast)
	low_accum_s, stable_accum_s, up_streak = 0.0, 0.0, 0
	cooldown_s = CFG.wait_up_s
	last_level_change_s = log_elapsed_s
	if CFG.enabled then
		apply_timecycle_level()
	end
	debug_log(string.format("PROFILE %s target=%d level=%.1f", PROFILES[index].id, CFG.target_fps, level))
end

-- Each row leaves out the other row's key, so both can never share one.
local function keys_without(other: string): { string }
	local list: { string } = {}
	for _, k in ipairs(FREE_KEYS) do
		if k ~= other then
			table.insert(list, k)
		end
	end
	return list
end

local function hud_label(): string
	return "Show on-screen HUD (" .. hud_key .. ")"
end

local hud_row = UI.toggle(hud_label(), hud_visible, function(on: boolean)
	set_hud_visible(on)
end)
local menu_key_row: any, hud_key_row: any
local function sync_key_rows()
	hud_row.label = hud_label()
	menu_key_row.options = keys_without(hud_key)
	menu_key_row.index = table.find(menu_key_row.options, menu_key) or 1
	hud_key_row.options = keys_without(menu_key)
	hud_key_row.index = table.find(hud_key_row.options, hud_key) or 1
end
menu_key_row = UI.choice("Menu hotkey", {}, 1, function(key: string)
	menu_key = key
	store_set("dynamic_fps_vi_menu_key", key)
	sync_key_rows()
end)
hud_key_row = UI.choice("HUD hotkey", {}, 1, function(key: string)
	hud_key = key
	store_set("dynamic_fps_vi_hud_key", key)
	sync_key_rows()
end)
sync_key_rows()

local menu = UI.menu("DynamicFPS-VI", {
	UI.choice("Profile", { PROFILES[1].label, PROFILES[2].label }, profile_index, function(_label: string, index: number)
		select_profile(index)
	end),
	hud_row,
	UI.toggle("Enable DynamicFPS-VI", CFG.enabled, function(on: boolean)
		CFG.enabled = on
		if on then
			apply_timecycle_level()
		else
			clear_timecycle_overrides()
			current_mult = 1.0
		end
	end),
	target_row,
	menu_key_row,
	hud_key_row,
	UI.action("Status", function()
		UI.notify(string.format(
			"FPS %.1f | Lvl %.0f%% | far %.0f | LOD %.2f | Pop %.0f%% (%d tc)",
			last_med_fps,
			level,
			current_far,
			current_detail,
			current_mult * 100,
			tc_applied_ok
		))
	end),
}, { footer = "v0.6.4 (timecycle + density + HUD)" })

UI.register("DynamicFPS-VI", menu, {
	desc = "Dynamic far_clip, LOD, and crowd/traffic stabilizer targeting stable FPS (v0.6.4).",
})

vise.on_tick(function(dt: number)
	if dt > 0 and dt < 1 then
		hud_inst_fps = if hud_inst_fps <= 0 then 1.0 / dt else hud_inst_fps * 0.9 + (1.0 / dt) * 0.1
	end
	if vise.input and vise.input.just_pressed and vise.input.just_pressed(hud_key) then
		set_hud_visible(not hud_visible)
	end
	hud_accum_s += dt
	if hud_accum_s >= HUD_REFRESH_S then
		hud_accum_s = 0.0
		refresh_hud()
	end
	UI.tick(dt)
	if CFG.enabled and not initial_tc_applied then
		apply_timecycle_level()
		initial_tc_applied = true
		if vise and type(vise.log) == "function" then
			pcall(vise.log, string.format("[DynamicFPS-VI] first tick: %d/%d timecycle overrides active (v0.6.4, profile %s)", tc_applied_ok, #TC_VARS, PROFILES[profile_index].id))
		end
	end
	if not CFG.enabled or dt <= 0 or dt >= 1 then
		return
	end
	apply_density_this_frame(current_mult)

	accum_s += dt
	frame_count += 1
	log_elapsed_s += dt
	total_ticks += 1
	if log_elapsed_s - last_log_s >= CFG.log_interval_s then
		last_log_s = log_elapsed_s
		debug_log(string.format("HEARTBEAT t=%.1fs ticks=%d dt=%.3f inst=%.2f median=%.2f samples=%d level=%.2f far=%.1f lod=%.3f pop=%.1f%% tc=%d cooldown=%.2f stable=%.2f streak=%d since_adjust=%.1fs", log_elapsed_s, total_ticks, dt, 1.0/dt, last_med_fps, #samples, level, current_far, current_detail, current_mult*100, tc_applied_ok, cooldown_s, stable_accum_s, up_streak, log_elapsed_s-last_level_change_s))
	end
	if accum_s >= CFG.tick_s then
		-- Average FPS over the whole tick window, not a single frame.
		local avg_fps = frame_count / accum_s
		step_controller(accum_s, avg_fps)
		accum_s = 0.0
		frame_count = 0
	end
end)

if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function()
		hud_panel:remove()
		clear_timecycle_overrides()
		current_mult = 1.0
		apply_density_this_frame(1.0)
	end)
end
