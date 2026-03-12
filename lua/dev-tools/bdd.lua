local M = {}

-- Clean text for human readable
local function clean_human(str)
    if not str then return "" end
    -- Replace underscores with spaces, trim edges, remove multiple spaces
    local cleaned = str:gsub("_", " "):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    return string.lower(cleaned)
end

-- Code_to_Human: Parses snake_case BDD into human readable pieces
function M.code_to_human(name)
    name = string.lower(name or "")
    
    local given_start, given_end = name:find("given")
    local when_start, when_end = name:find("when")
    local then_start, then_end = name:find("then")

    local given_text = ""
    local when_text = ""
    local then_text = ""

    if given_start then
        local end_idx = (when_start and (when_start - 1)) or (then_start and (then_start - 1)) or #name
        given_text = name:sub(given_end + 1, end_idx)
    end
    
    if when_start then
        local end_idx = (then_start and (then_start - 1)) or #name
        when_text = name:sub(when_end + 1, end_idx)
    end
    
    if then_start then
        then_text = name:sub(then_end + 1)
    end

    return {
        given = clean_human(given_text),
        when = clean_human(when_text),
        then_clause = clean_human(then_text)
    }
end

-- Human_to_Code: Parses float window lines back to snake_case
function M.human_to_code(lines)
    local code_parts = {}
    
    for _, line in ipairs(lines) do
        -- Extract prefix and content
        local prefix, content = line:match("^(%w+):%s*(.*)$")
        if prefix and content and content ~= "" then
            prefix = string.lower(prefix)
            content = string.lower(content)
            -- Replace non-alphanumeric chars with spaces, then spaces with underscores
            content = content:gsub("[^%w%s]", ""):gsub("%s+", "_")
            table.insert(code_parts, prefix .. "_" .. content)
        end
    end
    
    return table.concat(code_parts, "_"):gsub("_+", "_") -- Clean up double underscores
end

-- UI
function M.open_ui(initial_name, is_rename)
    local parsed = M.code_to_human(initial_name)
    local lines = {
        "Given: " .. parsed.given,
        "When: " .. parsed.when,
        "Then: " .. parsed.then_clause
    }

    -- Create scratch buffer
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    
    -- Setup floating window
    local width = 60
    local height = 3
    local win_opts = {
        relative = 'cursor',
        width = width,
        height = height,
        row = 1,
        col = 1,
        style = 'minimal',
        border = 'rounded',
        title = is_rename and " Rename BDD " or " Create BDD ",
        title_pos = "center"
    }

    local win = vim.api.nvim_open_win(buf, true, win_opts)
    
    -- Set some buffer options
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].filetype = "dev-tools-bdd"
    
    -- Apply highlight groups to prefixes
    for i, _ in ipairs(lines) do
        vim.api.nvim_buf_add_highlight(buf, -1, "Keyword", i-1, 0, 6)
    end

    -- Create keymap to apply changes
    local function apply_changes()
        local new_lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        local code_name = M.human_to_code(new_lines)
        
        vim.api.nvim_win_close(win, true)
        
        if code_name == "" then return end

        if is_rename then
            -- Simple fallback to rename word under cursor without LSP
            local cword = vim.fn.expand("<cword>")
            local line_idx = vim.fn.line(".") - 1
            local line_text = vim.api.nvim_get_current_line()
            local new_line_text = string.gsub(line_text, cword, code_name, 1)
            vim.api.nvim_set_current_line(new_line_text)
        else
            -- Create boilerplate at cursor
            local snippet = {
                "#[test]",
                "fn " .. code_name .. "() {",
                "    ",
                "}"
            }
            local row = vim.fn.line(".") - 1
            vim.api.nvim_buf_set_lines(0, row, row, false, snippet)
            -- Move cursor into the function
            vim.api.nvim_win_set_cursor(0, {row + 3, 4})
        end
    end

    -- Map Enter in normal mode and Ctrl+s in insert mode to apply
    vim.keymap.set('n', '<CR>', apply_changes, { buffer = buf, desc = "Apply BDD name" })
    vim.keymap.set('n', '<C-s>', apply_changes, { buffer = buf, desc = "Apply BDD name" })
    vim.keymap.set('i', '<C-s>', apply_changes, { buffer = buf, desc = "Apply BDD name" })
    -- Map Esc to cancel
    vim.keymap.set('n', 'q', '<cmd>q<cr>', { buffer = buf, desc = "Cancel" })
end

function M.create_bdd()
    M.open_ui("", false)
end

function M.rename_bdd()
    local current_word = vim.fn.expand("<cword>")
    M.open_ui(current_word, true)
end

return M
