-- Copyright © 2017, Braden, Sechs
-- Copyright © 2026, Linktri (modernization and EnemyBar2-style display)
-- All rights reserved.
--
-- Redistribution and use in source and binary forms, with or without
-- modification, are permitted provided that the following conditions are met:
--
--     * Redistributions of source code must retain the above copyright
--       notice, this list of conditions and the following disclaimer.
--     * Redistributions in binary form must reproduce the above copyright
--       notice, this list of conditions and the following disclaimer in the
--       documentation and/or other materials provided with the distribution.
--     * Neither the name of Omen nor the
--       names of its contributors may be used to endorse or promote products
--       derived from this software without specific prior written permission.
--
-- THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
-- ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
-- WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
-- DISCLAIMED. IN NO EVENT SHALL Braden OR Sechs BE LIABLE FOR ANY
-- DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
-- (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
-- LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
-- ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
-- (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
-- SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

_addon.name    = 'Omen'
_addon.author  = 'Braden, Sechs; modernized by Linktri'
_addon.version = '2.0.0'
_addon.commands = {'omen'}

local config = require('config')
local texts  = require('texts')
local images = require('images')

-- ---------------------------------------------------------------------------
-- Constants
-- ---------------------------------------------------------------------------
local OMEN_ZONE    = 292   -- Reisenjima Henge
local OMEN_MODE    = 161   -- Omen objective messages (time extensions use 121 and are ignored)
local MAX_OBJ      = 10
local BAR_HEIGHT   = 12
local STROKE       = {width = 2, alpha = 180, red = 50, green = 50, blue = 50}

-- Floors with these words in the objective are boss/treasure floors with no bonus objectives
local NO_BONUS_WORDS = {'Kin', 'Gin', 'Kei', 'Kyou', 'Fu', 'Ou', 'Craver', 'Gorger', 'Thinker', 'Treasure'}

local defaults = {
    pos = {x = 150, y = 300},
    font = 'Grammara',
    font_size = 9,
    header_size = 10,
    bar_width = 220,
    row_spacing = 30,          -- label + bar + gap
    show_anywhere = false,     -- show outside Omen (with the last floor's data)
    sounds = true,
    colors = {
        header  = {red = 200, green = 220, blue = 255},
        text    = {red = 255, green = 255, blue = 255},
        good    = {red = 80,  green = 255, blue = 128},
        bad     = {red = 255, green = 90,  blue = 90},
        warn    = {red = 255, green = 215, blue = 0},
        bar     = {red = 90,  green = 150, blue = 255},
        bar_bg  = {red = 60,  green = 60,  blue = 70},
    },
}

local settings = config.load(defaults)

-- ---------------------------------------------------------------------------
-- Objective types. Each pattern runs on the text after "N: " and captures the number.
-- Damage objectives are single-hit thresholds: done or not, no partial progress.
-- ---------------------------------------------------------------------------
local N = '([%d,]+)'
local TYPES = {
    {short = 'WS Damage', threshold = true,
     init = "^Reduce your foe's HP by .-"..N.." using a single weapon skill",
     eval = "^You have reduced your foe's HP by .-"..N.." using a single weapon skill",
     fail = "^You have failed to reduce your foe's HP by .-"..N.." using a single weapon skill"},
    {short = 'MB Damage', threshold = true,
     init = "^Reduce your foe's HP by .-"..N.." using a single magic burst",
     eval = "^You have reduced your foe's HP by .-"..N.." using a single magic burst",
     fail = "^You have failed to reduce your foe's HP by .-"..N.." using a single magic burst"},
    {short = 'Non-MB Nuke', threshold = true,
     init = "^Reduce your foe's HP by .-"..N.." using a single magic attack without",
     eval = "^You have reduced your foe's HP by .-"..N.." using a single magic attack without",
     fail = "^You have failed to reduce your foe's HP by .-"..N.." using a single magic attack without"},
    {short = 'Melee Round', threshold = true,
     init = "^Reduce your foe's HP by .-"..N.." in a single auto%-attack",
     eval = "^You have reduced your foe's HP by .-"..N.." in a single auto%-attack",
     fail = "^You have failed to reduce your foe's HP by .-"..N.." in a single auto%-attack"},
    {short = 'Kills',
     init = "^Vanquish "..N.." %a+",
     eval = "^You have vanquished "..N.." %a+",
     fail = "^You have failed to vanquish "..N.." %a+"},
    {short = 'Critical Hits',
     init = "^Deal "..N.." critical %a+ to your foes",
     eval = "^You have dealt "..N.." critical %a+ to your foes",
     fail = "^You have failed to deal "..N.." critical %a+ to your foes"},
    {short = 'Abilities',
     init = "^Use "..N.." %a+ on your foes",
     eval = "^You have used "..N.." %a+ on your foes",
     fail = "^You have failed to use "..N.." %a+ on your foes"},
    {short = 'Spells',
     init = "^Cast "..N.." %a+ on your foes",
     eval = "^You have cast "..N.." %a+ on your foes",
     fail = "^You have failed to cast "..N.." %a+ on your foes"},
    {short = 'Magic Bursts',
     init = "^Perform "..N.." magic %a+ on your foes",
     eval = "^You have performed "..N.." magic %a+ on your foes",
     fail = "^You have failed to perform "..N.." magic %a+ on your foes"},
    {short = 'Skillchains',
     init = "^Execute "..N.." %a+ using weapon %a+ on your foes",
     eval = "^You have executed "..N.." %a+ using weapon %a+ on your foes",
     fail = "^You have failed to execute "..N.." %a+ using weapon %a+ on your foes"},
    {short = 'All WS',
     init = "^Use "..N.." weapon %a+ on your foes",
     eval = "^You have used "..N.." weapon %a+ on your foes",
     fail = "^You have failed to use "..N.." weapon %a+ on your foes"},
    {short = 'Physical WS',
     init = "^Use "..N.." physical weapon %a+ on your foes",
     eval = "^You have used "..N.." physical weapon %a+ on your foes",
     fail = "^You have failed to use "..N.." physical weapon %a+ on your foes"},
    {short = 'Magic WS',
     init = "^Use "..N.." elemental weapon %a+ on your foes",
     eval = "^You have used "..N.." elemental weapon %a+ on your foes",
     fail = "^You have failed to use "..N.." elemental weapon %a+ on your foes"},
    {short = '500 HP Cures',
     init = "^Restore at least 500 HP "..N.." %a+",
     eval = "^You have restored at least 500 HP "..N.." %a+",
     fail = "^You have failed to restore at least 500 HP "..N.." %a+"},
}

-- ---------------------------------------------------------------------------
-- State
-- ---------------------------------------------------------------------------
local state = {
    floor_obj = 'Waiting for objectives...',
    floor_cleared = false,
    omens = 0,
    end_time = nil,          -- os.time() when bonus objectives expire
    objectives = {},         -- [n] = {type=, amt=, req=, failed=}
    hidden = false,          -- //omen toggles this
    setup = false,           -- //omen setup: demo data + dragging
}

local function reset_objectives()
    state.objectives = {}
    state.end_time = nil
    state.floor_cleared = false
end

local function in_omen()
    local info = windower.ffxi.get_info()
    return info and info.zone == OMEN_ZONE
end

local function to_number(s)
    return s and tonumber((s:gsub(',', '')))
end

local function has_bonus_objectives()
    for _, word in ipairs(NO_BONUS_WORDS) do
        if state.floor_obj:find('%f[%a]'..word..'%f[%A]') then return false end
    end
    return not state.floor_obj:find('^Waiting')
end

local function time_left()
    if not state.end_time then return nil end
    return math.max(0, state.end_time - os.time())
end

-- ---------------------------------------------------------------------------
-- Display (EnemyBar2 look: bold stroked text, textured bars)
-- ---------------------------------------------------------------------------
local ui = nil

local function rgb(c) return c.red, c.green, c.blue end

local function new_text(size)
    return texts.new('', {
        pos = {x = 0, y = 0},
        text = {size = size, font = settings.font, stroke = STROKE},
        flags = {bold = true, draggable = false, italic = false},
        bg = {visible = false},
    })
end

local function new_image(texture, width, color)
    return images.new({
        pos = {x = 0, y = 0},
        visible = false,
        color = {alpha = 255, red = color.red, green = color.green, blue = color.blue},
        size = {width = width, height = BAR_HEIGHT},
        texture = {path = windower.addon_path..texture, fit = true},
        repeatable = {x = 1, y = 1},
        draggable = false,
    })
end

local function destroy_ui()
    if not ui then return end
    for _, e in ipairs(ui.all) do e:destroy() end
    ui = nil
end

local function build_ui()
    destroy_ui()
    ui = {all = {}, rows = {}}
    local function keep(e) ui.all[#ui.all + 1] = e; return e end
    ui.header = keep(new_text(settings.header_size))
    ui.status = keep(new_text(settings.font_size))
    for i = 1, MAX_OBJ do
        ui.rows[i] = {
            label = keep(new_text(settings.font_size)),
            bg    = keep(new_image('bg_body.png', settings.bar_width, settings.colors.bar_bg)),
            fg    = keep(new_image('fg_body.png', settings.bar_width, settings.colors.bar)),
            cap   = keep(new_image('bg_cap.png', 1, settings.colors.bar_bg)),
        }
    end
end

local function hide_all()
    if not ui then return end
    for _, e in ipairs(ui.all) do e:hide() end
end

local function hide_row(row)
    row.label:hide(); row.bg:hide(); row.fg:hide(); row.cap:hide()
end

local function demo_state()
    return {
        floor_obj = 'Vanquish All Foes', floor_cleared = false, omens = 12, time_left = 187,
        objectives = {
            {type = 5, amt = 4, req = 6},
            {type = 1, amt = 0, req = 15000},
            {type = 9, amt = 3, req = 3},
            {type = 6, amt = 2, req = 10, failed = true},
        },
    }
end

local function current_view()
    if state.setup then return demo_state() end
    return {
        floor_obj = state.floor_obj, floor_cleared = state.floor_cleared,
        omens = state.omens, time_left = time_left(), objectives = state.objectives,
        no_bonus = not has_bonus_objectives(),
    }
end

local function render()
    if not ui then build_ui() end
    local visible = not state.hidden and (state.setup or in_omen() or settings.show_anywhere)
    if not visible then hide_all() return end

    local v = current_view()
    local c = settings.colors
    local x, y = settings.pos.x, settings.pos.y

    -- Header: floor objective (green once the floor is cleared)
    ui.header:text(v.floor_obj)
    ui.header:color(rgb(v.floor_cleared and c.good or c.header))
    ui.header:pos(x, y)
    ui.header:show()
    y = y + settings.header_size + 10

    -- Status line: omens and the bonus timer
    local status = 'Omens: '..v.omens
    local timer_col = c.text
    if not v.no_bonus and v.time_left then
        status = status..'     Bonus '..os.date('%M:%S', v.time_left)
        timer_col = v.time_left == 0 and c.bad or (v.time_left <= 60 and c.warn or c.text)
    end
    ui.status:text(status)
    ui.status:color(rgb(timer_col))
    ui.status:pos(x, y)
    ui.status:show()
    y = y + settings.font_size + 10

    -- Objective rows
    local shown = 0
    if not v.no_bonus then
        for n = 1, MAX_OBJ do
            local o = v.objectives[n]
            local row = ui.rows[n]
            if o and o.type then
                shown = shown + 1
                local t = TYPES[o.type]
                local done = o.req and o.req > 0 and o.amt >= o.req
                local expired = v.time_left == 0
                local failed = o.failed or (expired and not done)
                local req_txt = (o.req and o.req > 0) and tostring(o.req) or '?'
                local label
                if t.threshold then
                    label = ('%d. %s  %s+'):format(n, t.short, req_txt)
                else
                    label = ('%d. %s  %d/%s'):format(n, t.short, o.amt or 0, req_txt)
                end
                local col = done and c.good or (failed and c.bad or c.text)
                local fill = 0
                if done then
                    fill = 1
                elseif o.req and o.req > 0 and not t.threshold then
                    fill = math.min(1, (o.amt or 0) / o.req)
                end

                row.label:text(label)
                row.label:color(rgb(col))
                row.label:pos(x, y)
                row.label:show()

                local by = y + settings.font_size + 6
                row.bg:pos(x, by); row.bg:size(settings.bar_width, BAR_HEIGHT); row.bg:show()
                local w = math.floor(settings.bar_width * fill + 0.5)
                if w > 0 then
                    local fc = done and c.good or (failed and c.bad or c.bar)
                    row.fg:color(fc.red, fc.green, fc.blue)
                    row.fg:pos(x, by); row.fg:size(w, BAR_HEIGHT); row.fg:show()
                else
                    row.fg:hide()
                end
                row.cap:pos(x + settings.bar_width, by); row.cap:show()
                y = y + settings.row_spacing
            else
                hide_row(row)
            end
        end
    else
        for n = 1, MAX_OBJ do hide_row(ui.rows[n]) end
    end

    ui.bottom = y
end

-- ---------------------------------------------------------------------------
-- Text parsing
-- ---------------------------------------------------------------------------
local function play(file)
    if settings.sounds and windower.file_exists(windower.addon_path..file) then
        windower.play_sound(windower.addon_path..file)
    end
end

local function handle_objective(n, rest)
    if n < 1 or n > MAX_OBJ then return end
    for id, t in ipairs(TYPES) do
        local req = to_number(rest:match(t.init))
        if req then
            local o = state.objectives[n]
            if not o or o.type ~= id then
                o = {type = id, amt = 0}
                state.objectives[n] = o
            end
            o.req, o.failed = req, false
            return true
        end
        local failed = to_number(rest:match(t.fail))
        if failed then
            local o = state.objectives[n] or {type = id, amt = 0, req = -1}
            o.type, o.failed = id, true
            state.objectives[n] = o
            return true
        end
        local amt = to_number(rest:match(t.eval))
        if amt then
            local o = state.objectives[n]
            if not o or o.type ~= id then -- Loaded mid-floor: requirement unknown
                o = {type = id, amt = 0, req = -1}
                state.objectives[n] = o
            end
            o.amt = amt
            if t.threshold and (not o.req or o.req <= 0) then o.req = amt end
            return true
        end
    end
end

local function title_case(s)
    s = s:gsub('%p', ''):gsub('(%s%a)', string.upper)
    return (s:gsub(' The ', ' the '))
end

local function handle_text(original)
    local text = original:gsub('\127.', ''):gsub('^%s+', ''):gsub('%s+$', '')

    local n, rest = text:match('^(%d+): (.*)$')
    if n then
        if handle_objective(tonumber(n), rest) then render() end
        return
    end

    local omens = text:match('(%d+) omen')
    if omens then
        state.omens = tonumber(omens)
    elseif text:find('You have %d+ seconds remaining') then
        if not state.end_time then
            state.end_time = os.time() + tonumber(text:match('(%d+) seconds'))
        end
    elseif text:find('A spectral light flares up') then
        state.floor_cleared = true
        play('big_clear.wav')
    elseif text:find('A faint light twinkles into existence') then
        play('small_clear.wav')
    elseif text:find('^Vanquish') or text:find('^Open %d+ treasure portent') then
        if state.floor_cleared then reset_objectives() end
        state.floor_obj = title_case(text)
    elseif text:find('The light shall come even if you fail to obey') then
        if state.floor_cleared then reset_objectives() end
        state.floor_obj = 'Free Floor!'
    else
        return
    end
    render()
end

windower.register_event('incoming text', function(original, modified, mode)
    if mode == OMEN_MODE and in_omen() then handle_text(original) end
end)

-- ---------------------------------------------------------------------------
-- Timer, zoning, loading
-- ---------------------------------------------------------------------------
local last_tick = 0
windower.register_event('prerender', function()
    local now = os.clock()
    if now - last_tick < 0.25 then return end
    last_tick = now
    if state.end_time or state.setup then render() end
end)

windower.register_event('zone change', function(zone)
    state.floor_obj = 'Waiting for objectives...'
    state.omens = 0
    reset_objectives()
    render()
end)

windower.register_event('load', function()
    build_ui()
    render()
end)

windower.register_event('login', render)
windower.register_event('logout', hide_all)

windower.register_event('unload', destroy_ui)

-- ---------------------------------------------------------------------------
-- Dragging (setup mode only)
-- ---------------------------------------------------------------------------
local drag = nil

local function over_panel(mx, my)
    local x, y = settings.pos.x, settings.pos.y
    return mx >= x and mx <= x + settings.bar_width and my >= y and my <= (ui and ui.bottom or y + 40)
end

windower.register_event('mouse', function(type, mx, my, delta, blocked)
    if blocked or not state.setup then return end
    if type == 1 and over_panel(mx, my) then          -- left button down
        drag = {dx = mx - settings.pos.x, dy = my - settings.pos.y}
        return true
    elseif type == 0 and drag then                    -- move
        settings.pos.x, settings.pos.y = mx - drag.dx, my - drag.dy
        render()
        return true
    elseif type == 2 and drag then                    -- left button up
        drag = nil
        settings:save()
        return true
    end
end)

-- ---------------------------------------------------------------------------
-- Commands
-- ---------------------------------------------------------------------------
local function say(msg) windower.add_to_chat(207, 'Omen: '..msg) end

local HELP = {
    '//omen                 Show or hide the window',
    '//omen setup           Show sample data and drag the window; again to save',
    '//omen anywhere        Also show outside Omen (on/off)',
    '//omen size <n>        Font size (header is one larger)',
    '//omen width <n>       Bar width in pixels',
    '//omen sound           Floor-clear sounds on/off (big_clear.wav, small_clear.wav)',
    '//omen reset           Clear the tracked objectives',
    '//omen help            This list',
}

windower.register_event('addon command', function(cmd, arg)
    cmd = cmd and cmd:lower()
    if not cmd then
        state.hidden = not state.hidden
        say(state.hidden and 'Hidden.' or 'Shown.')
    elseif cmd == 'setup' then
        state.setup = not state.setup
        if not state.setup then settings:save() end
        say(state.setup and 'Setup mode: drag the window, then //omen setup again to save.' or 'Position saved.')
    elseif cmd == 'anywhere' then
        settings.show_anywhere = not settings.show_anywhere
        settings:save()
        say('Show outside Omen: '..(settings.show_anywhere and 'ON' or 'OFF'))
    elseif cmd == 'size' and tonumber(arg) then
        settings.font_size = math.max(6, math.min(30, tonumber(arg)))
        settings.header_size = settings.font_size + 1
        settings.row_spacing = settings.font_size + BAR_HEIGHT + 12
        settings:save()
        build_ui()
        say('Font size '..settings.font_size..'.')
    elseif cmd == 'width' and tonumber(arg) then
        settings.bar_width = math.max(80, math.min(800, tonumber(arg)))
        settings:save()
        build_ui()
        say('Bar width '..settings.bar_width..'.')
    elseif cmd == 'sound' or cmd == 'sounds' then
        settings.sounds = not settings.sounds
        settings:save()
        say('Sounds '..(settings.sounds and 'ON' or 'OFF'))
    elseif cmd == 'reset' then
        reset_objectives()
        say('Objectives cleared.')
    else
        for _, line in ipairs(HELP) do say(line) end
        return
    end
    render()
end)

-- Loaded while already logged in
if windower.ffxi.get_info().logged_in then
    build_ui()
    render()
end
