# read: https://nvf.notashelf.dev/configuring.html
# example: https://github.com/NotAShelf/nvf/blob/main/configuration.nix
# example: https://github.com/iynaix/dotfiles/blob/main/modules/shell/neovim/_settings.nix
{
  lib,
  pkgs,
  ...
}: {
  config.vim = {
    viAlias = true;
    vimAlias = true;
    lineNumberMode = "relNumber";
    preventJunkFiles = true;
    searchCase = "smart";

    globals = {
      mapleader = " ";
      maplocalleader = " ";
      direnv_cmd = lib.getExe pkgs.direnv;
    };

    extraPackages = with pkgs;
      [
        nodejs
        alejandra
        nixfmt
        tree-sitter
        ripgrep
        fd
      ]
      ++ lib.optionals (!stdenv.hostPlatform.isDarwin) [
        wl-clipboard
      ];

    extraPlugins = with pkgs.vimPlugins; {
      direnv = {
        package = direnv-vim;
      };
      promise-async = {
        package = promise-async;
      };
      nvim-ufo = {
        package = nvim-ufo;
      };
    };

    options = {
      wrap = false;
      cursorline = true;
      gdefault = true; # replace all by default
      magic = true;
      exrc = true; # use project specific vimrc
      smartindent = true;
      virtualedit = "block"; # allow cursor to move anywhere in visual block mode
      tabstop = 2;
      softtabstop = 2;
      shiftwidth = 2;
      expandtab = true;
      shiftround = true; # round indent to multiple of 'shiftwidth' for > and < command
      foldcolumn = "0";
      foldlevel = 99;
      foldlevelstart = 99;
      foldenable = true;
    };

    clipboard = {
      enable = true;
      registers = "unnamedplus";
    };

    spellcheck = {
      enable = true;
      programmingWordlist.enable = true;
    };

    diagnostics = {
      enable = true;
      config = {
        virtual_text = true;
        severity_sort = true;
      };
    };

    luaConfigPost = ''
      -- remove trailing whitespace on save
      vim.api.nvim_create_autocmd("BufWritePre", {
        pattern = "*",
        command = "silent! %s/\\s\\+$//e",
      })

      -- save on focus lost
      vim.api.nvim_create_autocmd("FocusLost", { pattern = "*",
        command = "silent! wa",
      })

      -- drop default gr* maps so plain `gr` fires instantly
      for _, k in ipairs({ "grn", "grr", "gra", "gri", "grt", "grx" }) do
        pcall(vim.keymap.del, { "n", "x" }, k)
      end

      -- reload with direnv when opening file
      vim.api.nvim_create_autocmd("User", {
        pattern = "DirenvLoaded",
        callback = function()
          local langs = { c = true, cpp = true, go = true, rust = true, python = true }
          for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(buf)
              and vim.bo[buf].buftype == ""
              and langs[vim.bo[buf].filetype]
            then
              vim.api.nvim_exec_autocmds("FileType", { buffer = buf })
            end
          end
        end,
      })

      -- no inline diagnostics for lua
      local vt = vim.diagnostic.handlers.virtual_text
      vim.diagnostic.handlers.virtual_text = {
        show = function(ns, bufnr, diagnostics, opts)
          if vim.bo[bufnr].filetype == "lua" then return end
          vt.show(ns, bufnr, diagnostics, opts)
        end,
        hide = vt.hide,
      }

      -- absolute line numbers in insert mode, relative otherwise
      vim.api.nvim_create_autocmd("InsertEnter", {
        pattern = "*",
        command = "set number norelativenumber",
      })
      vim.api.nvim_create_autocmd("InsertLeave", {
        pattern = "*",
        command = "set number relativenumber",
      })

      -- change number colours based on catppuccin to be more visible
      local function number_hl()
        local ok, palettes = pcall(require, "catppuccin.palettes")
        if not ok or not (vim.g.colors_name or ""):match("^catppuccin") then return end
        local c = palettes.get_palette()
        vim.api.nvim_set_hl(0, "LineNr", { fg = c.overlay2 })
        vim.api.nvim_set_hl(0, "LineNrAbove", { fg = c.overlay2 })
        vim.api.nvim_set_hl(0, "LineNrBelow", { fg = c.overlay2 })
        vim.api.nvim_set_hl(0, "CursorLineNr", { fg = c.lavender, bold = true })
      end
      number_hl()
      vim.api.nvim_create_autocmd("ColorScheme", { callback = number_hl })

      -- set nix formatter: alejandra by default, override with NIX_FORMATTER or :NixFmt
      vim.g.nix_formatter = vim.env.NIX_FORMATTER or "alejandra"

      vim.api.nvim_create_user_command("NixFmt", function(opts)
        if opts.args ~= "" then vim.g.nix_formatter = opts.args end
        vim.notify("nix formatter: " .. vim.g.nix_formatter)
      end, {
        nargs = "?",
        complete = function() return { "alejandra", "nixfmt" } end,
      })

      vim.api.nvim_create_user_command("UseNixfmt", function()
        vim.g.nix_formatter = "nixfmt"
        vim.notify("nix formatter: nixfmt")
      end, {})

      vim.api.nvim_create_user_command("UseAlejandra", function()
        vim.g.nix_formatter = "alejandra"
        vim.notify("nix formatter: alejandra")
      end, {})

      -- treesitter folds, indent as fallback
      require("ufo").setup({
        provider_selector = function()
          return { "treesitter", "indent" }
        end,
        preview = {
          mappings = {
            close = "<Esc>",
          },
        },
      })

      -- custom banner in dashboard
      local art = {
        "███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗",
        "████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║",
        "██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║",
        "██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║",
        "██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║",
        "╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝",
      }
      table.insert(art, "")
      vim.g.startify_custom_header =
        vim.fn["startify#pad"](vim.list_extend(art, vim.fn["startify#fortune#cowsay"]()))
    '';

    formatter.conform-nvim = {
      enable = true;
      setupOpts.formatters_by_ft.nix = lib.generators.mkLuaInline ''
        function() return { vim.g.nix_formatter } end
      '';
    };

    lsp = {
      enable = true;
      mappings = {
        goToDefinition = "gd";
        goToDeclaration = "gD";
        listImplementations = "gi";
        listReferences = null;
        renameSymbol = "<leader>rn";
        codeAction = "<leader>ca";
      };

      formatOnSave = true;
      otter-nvim.enable = true; # lsp for code embedded inside another file

      servers.rust-analyzer = {
        settings.rust-analyzer = {
          check = {
            command = "clippy";
          };
        };
      };

      # since I dont use lua for actual coding
      servers.emmylua_ls = {
        cmd = [(lib.getExe' pkgs.emmylua-ls "emmylua_ls")];
        filetypes = ["lua"];
        # deliberately no ".git", so it doesn't treat a whole repo as the project
        root_markers = [".emmyrc.json" ".luarc.json"];
        settings.emmylua.diagnostics.disable = ["undefined-global"];
      };
    };

    languages = {
      enableFormat = true;
      enableTreesitter = true;

      bash.enable = true;
      zsh.enable = true;
      env.enable = true;
      just.enable = true;

      clang.enable = true;
      cmake.enable = true;
      make.enable = true;
      vhdl.enable = true;
      arduino.enable = true;
      assembly.enable = true;
      # python.enable = true;
      go.enable = true;

      yaml.enable = true;
      toml.enable = true;
      json.enable = true;

      lua = {
        enable = true;
        lsp.enable = false; # terrible for my cpu
      };

      html.enable = true;
      css.enable = true;
      typescript.enable = true;

      nix = {
        enable = true;
        format.enable = false; # choose at runtime
        lsp.servers = ["nil"];
      };

      rust = {
        enable = true;
        extensions.crates-nvim.enable = false;
      };

      markdown = {
        enable = true;
        extensions.render-markdown-nvim = {
          enable = true;
          setupOpts.latex.enabled = false;
        };
      };
    };

    visuals = {
      nvim-web-devicons.enable = true;
      nvim-cursorline.enable = true;
      cinnamon-nvim.enable = true;
      fidget-nvim.enable = true;
      highlight-undo.enable = true;
      blink-indent.enable = true;
    };

    statusline = {
      lualine = {
        enable = true;
        integrations.breadcrumbs = {
          vanilla.enable = true;
          nvim-navic.enable = false;
          navbuddy.enable = false;
          lspsaga.enable = false;
        };
        setupOpts.sections.lualine_c = [
          (lib.generators.mkLuaInline ''{ "filename", path = 1 }'')
        ];
      };
    };

    autopairs.nvim-autopairs.enable = true;

    autocomplete = {
      blink-cmp = {
        enable = true;
        setupOpts.signature.enabled = true;
      };
    };

    snippets.luasnip.enable = true;

    git = {
      enable = true;
      gitsigns = {
        enable = true;
        mappings = {
          stageHunk = null;
          undoStageHunk = null;
          resetHunk = null;
          stageBuffer = null;
          resetBuffer = null;
          previewHunk = null;
          diffThis = null;
          diffProject = null;
          blameLine = null;
          toggleBlame = null;
          toggleDeleted = null;
          nextHunk = null;
          previousHunk = null;
        };
      };
    };

    filetree = {
      neo-tree = {
        enable = true;
        setupOpts.filesystem.hijack_netrw_behavior = "disabled";
      };
    };

    treesitter = {
      context.enable = false;
      autotagHtml = true;
    };

    binds = {
      whichKey = {
        enable = true;
        register."<leader>h" = null;
      };
      cheatsheet.enable = true;
    };

    # it has MRU shortcuts and fortune | cowsay ✨
    dashboard.startify = {
      enable = true;
      changeToVCRoot = true;
    };

    notify = {
      nvim-notify.enable = true;
    };

    projects = {
      project-nvim.enable = true;
    };

    utility = {
      direnv.enable = true;
      diffview-nvim.enable = true;
      surround.enable = true;
      multicursors.enable = false;
      smart-splits.enable = true;
      undotree.enable = true;
      grug-far-nvim.enable = true;
      motion = {
        hop.enable = false;
        leap.enable = true;
      };
      snacks-nvim = {
        enable = true;
        setupOpts.picker = {
          enabled = true;
          win.preview.wo = {
            number = false;
            relativenumber = false;
            signcolumn = "no";
            statuscolumn = "";
          };
          sources.lsp_symbols = {
            filter.default = true;
            format = lib.generators.mkLuaInline ''
              function(item, picker)
                local ret = Snacks.picker.format.lsp_symbol(item, picker)
                ret[#ret + 1] = { "  " .. (item.kind or ""), "Comment" }
                return ret
              end
            '';
          };
        };
      };
      images = {
        image-nvim.enable = false;
        img-clip.enable = true;
      };
      preview.markdownPreview.enable = true;
      oil-nvim = {
        enable = true;
        setupOpts = {
          default_file_explorer = true;
          delete_to_trash = true;
          skip_confirm_for_simple_edits = true;
          watch_for_changes = true;
          view_options.show_hidden = true;
          keymaps = {
            "<C-h>" = false; # conflicted with smart-splits
            "<C-l>" = false;
          };
          float = {
            padding = 2;
            border = "rounded";
            win_options.winblend = 0;
          };
        };
      };
    };

    notes = {
      neorg.enable = false;
      orgmode.enable = false;
      todo-comments = {
        enable = true;
        mappings = {
          quickFix = null;
          telescope = null;
          trouble = null;
        };
      };
    };

    terminal = {
      toggleterm = {
        enable = true;
        lazygit.enable = true;
        setupOpts = {
          direction = "float";
          float_opts.border = "curved";
        };
      };
    };

    ui = {
      borders.enable = true;
      noice.enable = true;
      colorizer.enable = true;
      illuminate.enable = true;
      fastaction.enable = true;
    };

    session = {
      nvim-session-manager.enable = false;
    };

    comments = {
      comment-nvim.enable = true;
    };
  };
}
