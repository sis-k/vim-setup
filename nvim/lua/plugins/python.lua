-- Run the debugpy adapter through uvx so it does not depend on a venv tied to the
-- system Python (see bin/debugpy-adapter). dap-python still runs the program being
-- debugged on the project's interpreter: $VIRTUAL_ENV, $CONDA_PREFIX, or a venv folder.
--
-- Without a cwd, debugpy runs a script from the script's own folder. Launch configs
-- here run from Neovim's working directory instead, as VS Code does; the extra
-- "file (cwd: file's folder)" config in the picker runs from the script's folder.
return {
    {
        "mfussenegger/nvim-dap-python",
        config = function()
            require("dap-python").setup(vim.fn.stdpath("config") .. "/bin/debugpy-adapter")

            local configs = require("dap").configurations.python
            for _, c in ipairs(configs) do
                if c.request == "launch" then
                    c.cwd = c.cwd or "${workspaceFolder}"
                end
            end
            table.insert(configs, {
                type = "python",
                request = "launch",
                name = "file (cwd: file's folder)",
                program = "${file}",
                cwd = "${fileDirname}",
            })
        end,
    },
}
