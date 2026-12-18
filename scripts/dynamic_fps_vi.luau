--!strict
-- DynamicFPS-VI v0.1 (`scripts/dynamic_fps_vi.luau`)
-- In-game dynamic FPS stabilizer for VISE (Luau).
-- v0.1 controls pedestrian & vehicle density (50%..100%) using the calibrated
-- fast-cut / slow-ramp-up algorithm (target 31 FPS, tolerance 2).

local UI = require("ui_kit")

local CFG = {
	enabled = true,
	target_fps = 31,
	tolerance = 2,
	pop_min = 0.50,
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

local level = 100.0 -- 0..100%
local samples: { number } = {}
local max_samples = math.max(1, math.floor(CFG.window_s / CFG.tick_s + 0.5))
local accum_s = 0.0
local cooldown_s = 0.0
local stable_accum_s = 0.0
local up_streak = 0
local last_med_fps = 0.0
local current_mult = 1.0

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

local function update_multiplier()
	local frac = math.clamp(level / 100.0, 0.0, 1.0)
	current_mult = CFG.pop_min + (1.0 - CFG.pop_min) * frac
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
		update_multiplier()
	elseif last_med_fps >= (CFG.target_fps - 1) then
		stable_accum_s += dt_tick
		if stable_accum_s >= CFG.stable_s and level < 100.0 then
			up_streak += 1
			local gain = math.min(CFG.step_up_max, CFG.step_up * (2 ^ (up_streak - 1)))
			level = math.min(100.0, level + gain)
			stable_accum_s = 0.0
			cooldown_s = CFG.wait_up_s
			update_multiplier()
		end
	else
		stable_accum_s = 0.0
	end
end

local menu = UI.menu("DynamicFPS-VI", {
	UI.toggle("Enable DynamicFPS-VI", CFG.enabled, function(on: boolean)
		CFG.enabled = on
		if not on then
			level = 100.0
			current_mult = 1.0
		end
	end),
	UI.slider("Target FPS", { min = 25, max = 60, step = 1, value = CFG.target_fps }, function(v: number)
		CFG.target_fps = math.floor(v + 0.5)
	end),
	UI.action("Status", function()
		UI.notify(string.format("FPS: %.1f | Level: %.0f%% | Density: %.0f%%", last_med_fps, level, current_mult * 100))
	end),
}, { footer = "v0.1 (Luau density control)" })

UI.register("DynamicFPS-VI", menu, {
	desc = "Dynamic crowd & traffic stabilizer targeting stable FPS (v0.1).",
})

vise.on_tick(function(dt: number)
	UI.tick(dt)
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
		current_mult = 1.0
		apply_density_this_frame(1.0)
	end)
end
