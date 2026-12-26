-- SekaiPop extras: window list, device panel, game hub, care panel, project board, projector card, desktop friend, sounds and swipes. Installed and replaced by install.sh, so put your
-- own changes in custom/keybinds.lua instead.
local BIN = (os.getenv("HOME") or "") .. "/.local/bin/"

local function exists(path)
    local f = io.open(path, "r")
    if f then f:close() end
    return f ~= nil
end

-- Alt+Tab: hold Alt and press Tab to move, let go to switch.
local alt_watch
local function tabs(name)
    return function()
        hl.dispatch(hl.dsp.global("sekai-tabs:" .. name))
        if alt_watch then alt_watch:set_enabled(false) end
        -- choose the window as soon as Alt is let go
        alt_watch = hl.timer(function()
            if hl.is_key_down(64) or hl.is_key_down(108) then return end   -- key codes of both Alt keys: with Shift held their names change
            alt_watch:set_enabled(false)
            hl.dispatch(hl.dsp.global("sekai-tabs:commit"))
        end, { timeout = 30, type = "repeat" })
    end
end
hl.bind("ALT + Tab", tabs("next"), { repeating = true, description = "Windows: Window list" })
hl.bind("ALT + SHIFT + Tab", tabs("prev"), { repeating = true, description = "Windows: Window list, backwards" })

hl.bind("SUPER + CTRL + D", hl.dsp.global("sekai-tabs:devices"), { description = "Shell (more): USB drives and phones" })
hl.bind("SUPER + CTRL + G", hl.dsp.global("sekai-tabs:games"), { description = "Shell (more): Game hub" })
hl.bind("SUPER + CTRL + X", hl.dsp.global("sekai-tabs:care"), { description = "Shell (more): Care: what slows the computer down" })
hl.bind("SUPER + CTRL + P", hl.dsp.global("sekai-tabs:projects"), { description = "Shell (more): Project board" })
hl.bind("SUPER + CTRL + H", hl.dsp.global("sekai-tabs:projector"), { description = "Shell (more): Projector or TV" })
hl.bind("SUPER + CTRL + L", hl.dsp.global("sekai-tabs:pointer"), { description = "Presenting: Laser, then spotlight, then off" })
hl.bind("SUPER + CTRL + B", hl.dsp.global("sekai-tabs:draw"), { description = "Presenting: Draw on the screen" })
hl.bind("SUPER + CTRL + N", hl.dsp.global("sekai-tabs:pause"), { description = "Presenting: Pause screen" })
hl.bind("SUPER + CTRL + C", hl.dsp.global("sekai-tabs:chibi"), { description = "Shell (more): Miyu on/off" })
hl.bind("SUPER + CTRL + M", hl.dsp.exec_cmd(BIN .. "sekai-sound toggle"), { description = "Media: Sound effects on/off" })
hl.bind("Print", hl.dsp.exec_cmd(BIN .. "sekai-sound play screenshot"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd(BIN .. "sekai-sound play screenshot"))

hl.on("hyprland.start", function()
    hl.exec_cmd(BIN .. "sekai-tabs-run")
    hl.exec_cmd(BIN .. "sekai-games daemon")
    hl.exec_cmd("sh -c '" .. BIN .. "sekai-sound daemon & sleep 3; " .. BIN .. "sekai-sound play login'")
    -- only after "sudo ./install.sh swipe on"
    if exists("/etc/udev/rules.d/70-sekai-touchpad.rules") then hl.exec_cmd(BIN .. "sekai-swipe") end
end)
