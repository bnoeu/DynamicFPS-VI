--!strict
-- DynamicFPS-VI v0.2 (`scripts/dynamic_fps_vi.luau`)
-- Full in-game dynamic FPS stabilizer for VISE (Luau).
-- Controls crowd/traffic density (50%..100%), far_clip (500..5000),
-- lod_mult (0.30..1.00), grass, and indirect lighting using the calibrated
-- fast-cut / slow-ramp-up algorithm (target 31 FPS, tolerance 2).

local UI = require("ui_kit")

local CFG = {
	enabled = true,
	target_fps = 31,
	tolerance = 2,
	pop_min = 0.50,
	far_min = 500.0,
	far_max = 5000.0,
	detail_min = 0.30,
	phase_pop = 20.0,
	phase_far = 70.0,
	phase_rest = 35.0,
	tick_s = 0.5,
	window_s = 1.5,
	stable_s = 6.0,
	wait_up_s = 3.0,
	wait_down_s = 0.2,
	step_up = 2,
	step_up_max = 4,
	cut_min = 8,
	cut_double_fps = 1.5,
	cut_max = 60,
}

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

-- Start near far_clip 750 (~29% on the 0..100 scale) just like tc_auto_completo.py
local level = 29.0
local samples: { number } = {}
local max_samples = math.max(1, math.floor(CFG.window_s / CFG.tick_s + 0.5))
local accum_s = 0.0
local cooldown_s = 0.0
local stable_accum_s = 0.0
local up_streak = 0
local last_med_fps = 0.0
local current_mult = 1.0
local current_far = 750.0
local current_detail = CFG.detail_min
local tc_applied_ok = 0
local initial_tc_applied = false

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
	pcall(vise.native.call, "PED::SET_PED_DENSITY_MULTIPLIER_THIS_FRAME", "f->", mult)
	pcall(vise.native.call, "PED::SET_SCENARIO_PED_DENSITY_MULTIPLIER_THIS_FRAME", "f->", mult)
	pcall(vise.native.call, "VEHICLE::SET_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f->", mult)
	pcall(vise.native.call, "VEHICLE::SET_RANDOM_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f->", mult)
	pcall(vise.native.call, "VEHICLE::SET_PARKED_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f->", mult)
end

local function apply_timecycle_level()
	if not (vise and vise.native and vise.native.call) then
		return
	end
	local q = math.clamp(level / 100.0, 0.0, 1.0)
	local fp = CFG.phase_pop / 100.0
	local f1 = CFG.phase_far / 100.0
	local r0 = CFG.phase_rest / 100.0

	current_mult = CFG.pop_min + (1.0 - CFG.pop_min) * math.min(q / fp, 1.0)
	local t1 = math.clamp((q - fp) / (f1 - fp), 0.0, 1.0)
	local t2 = math.max(0.0, (q - r0) / (1.0 - r0))

	current_far = CFG.far_min * ((CFG.far_max / CFG.far_min) ^ t1)
	current_detail = CFG.detail_min + (1.0 - CFG.detail_min) * t2

	local ok_count = 0
	for _, v in ipairs(TC_VARS) do
		if v.hash ~= 0 then
			local val: number
			if v.name == "far_clip" then
				val = current_far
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

	if cooldown_s > 0 then
		cooldown_s = math.max(0.0, cooldown_s - dt_tick)
		return
	end

	local low_limit = CFG.target_fps - CFG.tolerance
	if last_med_fps < low_limit then
		local deficit = low_limit - last_med_fps
		local cut = CFG.cut_min * (2 ^ (deficit / CFG.cut_double_fps))
		cut = math.clamp(cut, CFG.cut_min, CFG.cut_max)
		level = math.max(0.0, level - cut)
		up_streak = 0
		stable_accum_s = 0.0
		cooldown_s = CFG.wait_down_s
		apply_timecycle_level()
	elseif last_med_fps >= (CFG.target_fps - 1) then
		stable_accum_s += dt_tick
		if stable_accum_s >= CFG.stable_s and level < 100.0 then
			up_streak += 1
			local gain = math.min(CFG.step_up_max, CFG.step_up * (2 ^ (up_streak - 1)))
			level = math.min(100.0, level + gain)
			stable_accum_s = 0.0
			cooldown_s = CFG.wait_up_s
			apply_timecycle_level()
		end
	else
		stable_accum_s = 0.0
	end
end


local menu = UI.menu("DynamicFPS-VI", {
	UI.toggle("Enable DynamicFPS-VI", CFG.enabled, function(on: boolean)
		CFG.enabled = on
		if on then
			apply_timecycle_level()
		else
			clear_timecycle_overrides()
			current_mult = 1.0
		end
	end),
	UI.slider("Target FPS", { min = 25, max = 60, step = 1, value = CFG.target_fps }, function(v: number)
		CFG.target_fps = math.floor(v + 0.5)
	end),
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
}, { footer = "v0.2 (timecycle + density)" })

UI.register("DynamicFPS-VI", menu, {
	desc = "Dynamic far_clip, LOD, and crowd/traffic stabilizer targeting stable FPS (v0.2).",
})

vise.on_tick(function(dt: number)
	UI.tick(dt)
	if CFG.enabled and not initial_tc_applied then
		apply_timecycle_level()
		initial_tc_applied = true
		if vise and type(vise.log) == "function" then
			pcall(vise.log, string.format("[DynamicFPS-VI] first tick: %d/%d timecycle overrides active", tc_applied_ok, #TC_VARS))
		end
	end)
	if not CFG.enabled or dt <= 0 or dt >= 1 then
		return
	end
	apply_density_this_frame(current_mult)

	accum_s += dt
	if accum_s >= CFG.tick_s then
		local inst_fps = 1.0 / dt
		step_controller(accum_s, inst_fps)
		accum_s = 0.0
	end
end)

if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function()
		clear_timecycle_overrides()
		current_mult = 1.0
		apply_density_this_frame(1.0)
	end)
end
