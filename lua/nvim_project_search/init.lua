local M = {}
local backend = "native"
local function native() return require("nvim_project_search.native") end
local function telescope() return require("telescope.builtin") end

local function attach_file_keys(prompt, map)
    local actions = require("telescope.actions")
    local state = require("telescope.actions.state")
    local function open()
        local picker = state.get_current_picker(prompt)
        local entry = state.get_selected_entry()
        if not entry then return end
        local filename = entry.path or entry.filename or entry.value
        if type(filename) ~= "string" or #picker:get_multi_selection() > 0 then
            return actions.select_tab_drop(prompt)
        end
        local path = vim.fs.normalize(filename, { expand_env = false })
        if not path:match("^/") and not path:match("^%a:/") and picker.cwd then
            path = picker.cwd .. "/" .. path
        end
        actions.close(prompt)
        local core = require("nvim_editor_core")
        core.open_file(vim.fn.fnamemodify(path, ":p"), { line = entry.lnum, col = entry.col and entry.col - 1 })
    end
    map("n", "<CR>", open)
    map("i", "<CR>", open)
    return true
end

function M.setup(opts)
    backend = (opts and opts.backend) or "native"
    assert(backend == "native" or backend == "telescope", "Unknown project search backend")
end

function M.find()
    if backend == "telescope" then return telescope().find_files({ attach_mappings = attach_file_keys }) end
    return native().find()
end

function M.recent()
    if backend == "telescope" then return telescope().oldfiles({ attach_mappings = attach_file_keys }) end
    return native().recent()
end

function M.grep(ignored)
    if backend == "telescope" then
        return telescope().live_grep({
            vimgrep_arguments = require("nvim_project_search.rg").grep_args(ignored), attach_mappings = attach_file_keys,
        })
    end
    return native().grep(ignored)
end

function M.replace(ignored, initial)
    if backend == "telescope" then return require("nvim_project_search.replace").search(ignored, initial) end
    local cwd = vim.fn.getcwd()
    vim.ui.input({ prompt = "Find project text (literal): ", default = initial }, function(query)
        if not query or query == "" then return end
        local matches = native().matches(cwd, query, { ignored = ignored, case_sensitive = true })
        if #matches == 0 then vim.notify("No matches in the scanned files"); return end
        vim.fn.setqflist({}, " ", { title = "Review replacement: " .. query, items = matches })
        vim.cmd("copen")
        vim.ui.input({ prompt = "Replace literal '" .. query .. "' with: " }, function(replacement)
            if replacement == nil then return end
            vim.ui.select({ "Replace in buffers", "Cancel" }, { prompt = "Replace matches on " .. #matches .. " lines?" },
                function(choice)
                    if choice ~= "Replace in buffers" then return end
                    local result = M.apply(matches, query, replacement, cwd)
                    vim.notify(("Changed %d files, skipped %d buffers or lines"):format(result.changed, result.skipped))
                    if #result.errors > 0 then vim.notify(table.concat(result.errors, "\n"), vim.log.levels.ERROR) end
                end)
        end)
    end)
end

function M.replace_word()
    return M.replace(false, vim.fn.expand("<cword>"))
end

function M.apply(entries, search, replacement, cwd)
    return require("nvim_project_search.replace").apply(entries, search, replacement, cwd)
end

function M.todos(restricted) return native().todos(restricted) end
function M.todo_jump(backward) return native().todo_jump(backward) end

return M
