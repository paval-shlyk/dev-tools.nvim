if vim.g.loaded_dev_tools then
    return
end
vim.g.loaded_dev_tools = true

local bdd = require("dev-tools.bdd")

vim.api.nvim_create_user_command("BDDCreate", function()
    bdd.create_bdd()
end, { desc = "Create a new BDD test function" })

vim.api.nvim_create_user_command("BDDRename", function()
    bdd.rename_bdd()
end, { desc = "Rename the BDD test function under the cursor" })

-- Default convenient keymaps
vim.keymap.set("n", "<leader>cn", ":BDDCreate<CR>", { desc = "Create BDD function" })
vim.keymap.set("n", "<leader>cr", ":BDDRename<CR>", { desc = "Rename BDD function" })
