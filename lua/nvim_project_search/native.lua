local M = {}
local core = require("nvim_editor_core")
local skipped = { [".git"] = true, node_modules = true, __pycache__ = true, [".venv"] = true,
    venv = true, target = true, [".cache"] = true }
local function collect(root, ignored)
    local files, pending, dirs = {}, { root }, 0
    while #pending > 0 and #files < 5000 and dirs < 5000 do
        local dir = table.remove(pending); dirs = dirs + 1
        local scan = vim.uv.fs_scandir(dir)
        if scan then while true do
            local name, kind = vim.uv.fs_scandir_next(scan)
            if not name then break end
            local path = dir .. "/" .. name
            if kind == "directory" and name ~= ".git" and (ignored or not skipped[name]) then pending[#pending + 1] = path
            elseif kind == "file" and name ~= ".git" then
                files[#files + 1] = path
                if #files >= 5000 then break end
            end
        end end
    end
    table.sort(files)
    if #pending > 0 or #files >= 5000 then vim.notify("File list limited to 5000 entries", vim.log.levels.WARN) end
    return files
end
function M.find()
    vim.ui.select(collect(vim.fn.getcwd()), { prompt = "Find files",
        format_item = function(path) return vim.fn.strtrans(vim.fn.fnamemodify(path, ":~:.")) end },
        function(path) if path then core.open_file(path) end end)
end
function M.recent()
    local items = {}
    for _, path in ipairs(vim.v.oldfiles) do if vim.fn.filereadable(path) == 1 then items[#items + 1] = path end end
    vim.ui.select(items, { prompt = "Recent files" }, function(path)
        if path then core.open_file(path) end
    end)
end
local function read_text_lines(path)
    local ok, lines = pcall(vim.fn.readfile, path)
    if not ok then return end
    -- readfile() represents an embedded NUL as a newline inside a list item.
    for _, line in ipairs(lines) do
        if line:find("\n", 1, true) then return end
    end
    return lines
end

local function literal_matcher(query, ignore)
    if not ignore then return function(line) return line:find(query, 1, true) end end
    -- Match the original string so Unicode case folding cannot shift byte columns.
    local regex = vim.regex([[\c\V]] .. vim.fn.escape(query, [[\]]))
    return function(line)
        local offset = regex:match_str(line)
        return offset and offset + 1
    end
end

function M.matches(cwd, query, opts)
    opts = opts or {}
    if not query or query == "" then return {} end
    local items, bytes = {}, 0
    local ignore = not opts.case_sensitive and vim.o.ignorecase
        and not (vim.o.smartcase and query ~= vim.fn.tolower(query))
    local match = opts.pattern or literal_matcher(query, ignore)
    for _, path in ipairs(collect(cwd, opts.ignored)) do
        local stat = vim.uv.fs_stat(path)
        if stat and stat.size <= 1024 * 1024 and bytes + stat.size <= 16 * 1024 * 1024 then
            bytes = bytes + stat.size
            local lines = read_text_lines(path)
            if lines then for row, line in ipairs(lines) do
                local first = match(line)
                if first then items[#items + 1] = { filename = path, lnum = row, col = first, text = line } end
                if #items >= 2000 then break end
            end end
        end
        if bytes >= 16 * 1024 * 1024 or #items >= 2000 then break end
    end
    return items
end

function M.grep(ignored, pattern, title)
    local cwd = vim.fn.getcwd()
    local function search(query)
        if not query or query == "" then return end
        local items = M.matches(cwd, query, { ignored = ignored, pattern = pattern })
        vim.fn.setqflist({}, " ", { title = title or ("Find: " .. query), items = items })
        if #items > 0 then vim.cmd("copen") else vim.notify("No matches in the scanned files") end
    end
    if pattern then search(title) else vim.ui.input({ prompt = "Find project text (literal): " }, search) end
end
function M.todos(restricted)
    local allowed = restricted and { TODO = true, FIX = true, FIXME = true }
        or { TODO = true, FIX = true, FIXME = true, HACK = true, WARN = true, PERF = true, NOTE = true, TEST = true }
    M.grep(false, function(line)
        local offset = 1
        while offset <= #line do
            local first, last, word = line:find("%f[%w_]([A-Z]+)%f[^%w_]", offset)
            if not first then return end
            if allowed[word] then return first end
            offset = last + 1
        end
    end, restricted and "TODO / FIXME" or "TODO comments")
end
function M.todo_jump(backward)
    vim.fn.search([[\C\<\(TODO\|FIX\|FIXME\|HACK\|WARN\|PERF\|NOTE\|TEST\)\>]], backward and "bW" or "W")
end
return M
