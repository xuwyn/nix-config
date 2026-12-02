let
  mkKeymap = mode: key: action: {inherit mode key action;};
  mkKeymapWithOpts = mode: key: action: opts:
    (mkKeymap mode key action) // opts;
in {
  vim = {
    keymaps = [
      # insert mode
      (mkKeymapWithOpts "i" "jk" "<ESC>" {desc = "Exit insert mode";})
      # Snacks
      (mkKeymapWithOpts "n" "<leader>ff" "function() Snacks.picker.files() end" {
        lua = true;
        desc = "Find files";
      })
      (mkKeymapWithOpts "n" "<leader>fg" "function() Snacks.picker.grep() end" {
        lua = true;
        desc = "Grep";
      })
      (mkKeymapWithOpts "n" "<leader>fb" "function() Snacks.picker.buffers() end" {
        lua = true;
        desc = "Buffers";
      })
      (mkKeymapWithOpts "n" "gr" "function() Snacks.picker.lsp_references() end" {
        lua = true;
        desc = "References";
      })
      (mkKeymapWithOpts "n" "<leader>fS" "function() Snacks.picker.lsp_workspace_symbols() end" {
        lua = true;
        desc = "Workspace symbols";
      })
      (mkKeymapWithOpts "n" "<leader>fs" "function() Snacks.picker.lsp_symbols() end" {
        lua = true;
        desc = "Document symbols";
      })
      # file tree
      (mkKeymapWithOpts "n" "<leader>fe" "<cmd>Neotree toggle<CR>" {desc = "File browser toggle";})
      (mkKeymapWithOpts "n" "-" "<cmd>Oil<CR>" {desc = "Open parent directory (oil)";})
      (mkKeymapWithOpts "n" "<leader>fo" "<cmd>Oil --float<CR>" {desc = "Oil (float)";})
      # terminal
      (mkKeymapWithOpts "n" "<leader>t" "<cmd>ToggleTerm<CR>" {desc = "Toggle terminal";})
      # comments
      (mkKeymapWithOpts "n" "<leader>." "<cmd>lua require('Comment.api').toggle.linewise.current()<CR>" {desc = "Comment line";})
      (mkKeymapWithOpts "v" "<leader>." "<esc><cmd>lua require('Comment.api').toggle.linewise(vim.fn.visualmode())<CR>" {desc = "Comment selection";})
      # diagnostics
      (mkKeymapWithOpts "n" "<leader>dj" "function() vim.diagnostic.jump({ count = 1 }) end" {
        lua = true;
        desc = "Go to next diagnostic";
      })
      (mkKeymapWithOpts "n" "<leader>dk" "function() vim.diagnostic.jump({ count = -1 }) end" {
        lua = true;
        desc = "Go to previous diagnostic";
      })
      (mkKeymapWithOpts "n" "<leader>dl" "<cmd>lua vim.diagnostic.open_float()<CR>" {desc = "Show diagnostic details";})
      (mkKeymapWithOpts "n" "<leader>dt" "function() Snacks.picker.diagnostics() end" {
        lua = true;
        desc = "Workspace diagnostics";
      })
      # folding (nvim-ufo)
      (mkKeymapWithOpts "n" "zR" "function() require('ufo').openAllFolds() end" {
        lua = true;
        desc = "Open all folds";
      })
      (mkKeymapWithOpts "n" "zM" "function() require('ufo').closeAllFolds() end" {
        lua = true;
        desc = "Close all folds";
      })
      (mkKeymapWithOpts "n" "zp" "function() require('ufo').peekFoldedLinesUnderCursor() end" {
        lua = true;
        desc = "Peek folded lines";
      })
      # disable accidental F1 across modes
      (mkKeymapWithOpts ["n" "i" "v" "x" "s" "o" "t" "c"] "<F1>" "<Nop>" {desc = "Disable accidental F1 help";})
      # help
      (mkKeymapWithOpts "n" "<leader>h" ":help<Space>" {
        desc = "Open :help prompt";
        nowait = true;
      })
      (mkKeymapWithOpts "n" "<leader>H" ":help <C-r><C-w><CR>" {desc = "Help for word under cursor";})
    ];
  };
}
