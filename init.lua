-- Disable settings for security
vim.o.backup = false -- No backup files
vim.o.modeline = false -- No modeline exploits
vim.o.shada = "" -- Don't store session data
vim.o.swapfile = false -- Don't store swapfile
vim.o.undofile = false -- Don't store undofile
vim.o.viminfo = "" -- Legacy version of shada
vim.o.writebackup = false -- Don't write backups on conflict

-- Convenience opts
vim.o.confirm = true -- Give prompt for exiting without saving
vim.o.splitbelow = true -- Better split
vim.o.splitright = true -- Better split
vim.o.expandtab = true -- Expand tabs
vim.o.tabstop = 2 -- Better tabs.
vim.o.softtabstop = 2 -- Better tabs.
vim.o.shiftwidth = 2 -- Better shifts.

-- Convenience mappings
vim.keymap.set("i", "jk", "<Esc>", { desc = "quick escape" })
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "quick noh" })
vim.keymap.set("n", "<C-h>", "<C-w><C-h>", { desc = "quick window switch" })
vim.keymap.set("n", "<C-l>", "<C-w><C-l>", { desc = "quick window switch" })
vim.keymap.set("n", "<C-j>", "<C-w><C-j>", { desc = "quick window switch" })
vim.keymap.set("n", "<C-k>", "<C-w><C-k>", { desc = "quick window switch" })
vim.keymap.set("c", "<C-k>", "<Up>", { desc = "quick scroll history" })
vim.keymap.set("c", "<C-j>", "<Down>", { desc = "quick scroll history" })

local gpg_group = vim.api.nvim_create_augroup("GPG", { clear = true })

-- Autocommand to handle reading gpg files.
vim.api.nvim_create_autocmd({ "BufReadCmd", "FileReadCmd" }, {
  group = gpg_group,
  pattern = { "*.gpg" },
  callback = function(args)
    if not vim.uv.fs_stat(args.file) then
      -- No file to read.
      return
    end

    local result = vim
      .system({ "gpg", "--decrypt", "--no-tty", "--quiet", args.file }, {
        text = true,
        env = {
          GPG_TTY = "", -- Unset GPG_TTY to get clean errors when trying to use an unsupported tty program
        },
      })
      :wait()

    if result.code ~= 0 then
      print(
        "GPG decryption failed with error code "
          .. result.code
          .. ".\n"
          .. (result.stderr or "")
          .. "\nIs your gpg-agent using a pinentry version which does not require the tty (such as pinentry-mac or pinentry-xdg)?"
      )
      return
    end

    local lines = vim.split(result.stdout, "\n", { trimempty = false })
    lines[#lines] = nil -- Remove extra newline at end
    vim.api.nvim_buf_set_lines(0, 0, -1, true, lines)
  end,
})

-- Autocommand to handle writing gpg files.
vim.api.nvim_create_autocmd({ "BufWriteCmd", "FileWriteCmd" }, {
  group = gpg_group,
  pattern = { "*.gpg" },
  callback = function(args)
    -- Check for overwrite.
    local tmpfile = nil
    if vim.uv.fs_stat(args.file) then
      local response = vim.fn.input(args.file .. " already exists, do you want to overwrite? (y/[n])\n")
      if response == "n" or response == "" then
        return
      elseif response ~= "y" then
        print("\nUnknown response " .. response .. "... Aborting!")
        return
      end

      -- Move into tempfile to allow recovery if our write fails. This is the *encrypted* file, so
      -- no security risk having this around.
      tmpfile = vim.fn.tempname()
      print("\nMoving into tempfile " .. tmpfile .. " in case write fails")
      local mv_result = vim.system({ "mv", args.file, tmpfile }):wait()
      if mv_result.code ~= 0 then
        print("\nFailed to create backup. Aborting!")
        return
      end
    end

    -- Get buffer content
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local content = table.concat(lines, "\n")
    if #content > 0 then
      content = content .. "\n"
    end

    local result = vim
      .system({ "gpg", "-c", "-o", args.file }, {
        stdin = content,
        text = true,
        env = {
          GPG_TTY = "", -- Unset GPG_TTY to get clean errors when trying to use an unsupported tty program
        },
      })
      :wait()

    if result.code ~= 0 then
      print(
        "\nGPG encryption failed with error code "
          .. result.code
          .. ".\n"
          .. (result.stderr or "")
          .. "\nIs your gpg-agent using a pinentry version which does not require the tty (such as pinentry-mac or pinentry-xdg)?"
      )

      if tmpfile then
        print("\nRestoring backup from " .. tmpfile)
        vim.system({ "mv", tmpfile, args.file }):wait()
      end
      return
    end

    vim.bo.modified = false

    -- Clean up tempfile if we created one.
    if tmpfile then
      print("\nCleaning up tempfile " .. tmpfile)
      vim.system({ "rm", tmpfile }):wait()
    end
  end,
})

-- Autocommand to avoid writes to non-gpg-files.
vim.api.nvim_create_autocmd({ "BufWriteCmd", "FileWriteCmd" }, {
  group = gpg_group,
  pattern = "*",
  callback = function(args)
    if vim.fn.fnamemodify(args.file, ":e") ~= "gpg" then
      print("Attempting to write gpg-encrypted file to non-encrypted file. Aborting!")
    end
  end,
})
