-- Debug mode: after <leader>dd, single keys step and continue until <Esc>. Movement
-- keys move the cursor and stay in debug mode; any other key leaves it and then runs
-- as usual. (which-key's loop mode is not used: it replays an unknown key as
-- <leader>d<key>, so <Up> became `d<Up>` and deleted lines.)

local function dap(fn)
    return function()
        require("dap")[fn]()
    end
end

local actions = {
    { "c", "continue", dap("continue") },
    { "O", "over", dap("step_over") },
    { "i", "into", dap("step_into") },
    { "o", "out", dap("step_out") },
    { "C", "to cursor", dap("run_to_cursor") },
    { "b", "breakpoint", dap("toggle_breakpoint") },
    { "t", "terminate", dap("terminate"), exit = true },
}

local moves = {}
for _, key in ipairs({
    "h",
    "j",
    "k",
    "l",
    "<Up>",
    "<Down>",
    "<Left>",
    "<Right>",
    "<PageUp>",
    "<PageDown>",
    "<C-d>",
    "<C-u>",
    "<C-e>",
    "<C-y>",
    "<C-f>",
    "<C-b>",
    "<ScrollWheelUp>",
    "<ScrollWheelDown>",
}) do
    -- Spell each key as keytrans() does (<C-U>, not <C-u>), to match what is typed.
    moves[vim.fn.keytrans(vim.keycode(key))] = true
end

local hint_win

local function close_hint()
    if hint_win and vim.api.nvim_win_is_valid(hint_win) then
        vim.api.nvim_win_close(hint_win, true)
    end
    hint_win = nil
end

local function open_hint()
    local parts = {}
    for _, a in ipairs(actions) do
        parts[#parts + 1] = a[1] .. " " .. a[2]
    end
    parts[#parts + 1] = "<Esc> leave"
    local text = " DEBUG  " .. table.concat(parts, "  ") .. " "
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { text })
    hint_win = vim.api.nvim_open_win(buf, false, {
        relative = "editor",
        anchor = "SE",
        row = vim.o.lines - vim.o.cmdheight - 1,
        col = vim.o.columns,
        width = math.min(vim.fn.strdisplaywidth(text), vim.o.columns - 2),
        height = 1,
        style = "minimal",
        border = "rounded",
        focusable = false,
        noautocmd = true,
        zindex = 250,
    })
    vim.bo[buf].bufhidden = "wipe"
end

local by_key = {}
for _, a in ipairs(actions) do
    by_key[a[1]] = a
end

-- Keys are read in one loop so none reach normal mode between presses. Debugger events
-- still run while getcharstr() waits; the timer redraws so their cursor jumps show.
local function run()
    local timer = assert(vim.uv.new_timer())
    timer:start(
        50,
        100,
        vim.schedule_wrap(function()
            vim.cmd.redraw()
        end)
    )
    local replay
    while true do
        vim.cmd.redraw()
        local ok, char = pcall(vim.fn.getcharstr)
        if not ok then
            break
        end
        local key = vim.fn.keytrans(char)
        local action = by_key[key]
        if action then
            local done, err = pcall(action[3])
            if not done then
                vim.notify(tostring(err), vim.log.levels.ERROR)
            end
            if action.exit then
                break
            end
        elseif moves[key] then
            -- :normal! runs only this key, as Vim's own motion; feedkeys would also run
            -- any keys typed after it, outside debug mode.
            pcall(vim.cmd.normal, { char, bang = true })
        else
            replay = key ~= "<Esc>" and char or nil
            break
        end
    end
    timer:stop()
    timer:close()
    close_hint()
    if replay then
        vim.api.nvim_feedkeys(replay, "m", false)
    end
end

local function debug_mode()
    if hint_win then
        return
    end
    open_hint()
    run()
end

return {
    {
        "mfussenegger/nvim-dap",
        keys = {
            { "<leader>dd", debug_mode, desc = "Debug Mode (single keys, <Esc> to leave)" },
        },
    },
}
