return {
	{
		"LazyVim/LazyVim",
		init = function()
			vim.keymap.set({ "i", "x", "s", "o" }, "kj", "<Esc>", { desc = "Return to Normal mode" })
			vim.keymap.set("c", "kj", "<C-c>", { desc = "Cancel command line" })
			vim.keymap.set("t", "kj", [[<C-\><C-n>]], { desc = "Leave Terminal mode" })
		end,
	},
}
