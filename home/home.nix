{ config, lib, pkgs, username, ... }:
let
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
in
{
  home.username = username;
  home.homeDirectory = if isDarwin then "/Users/${username}" else "/home/${username}";
  home.stateVersion = "25.05";

  # Per-user packages (not configured by a home-manager module).
  home.packages = with pkgs; [
    gettext
  ];

  # Put ~/.local/bin on PATH (declaratively, via hm-session-vars).
  # This is where local shims live, e.g. the `docker` -> `podman` shim.
  home.sessionPath = [ "$HOME/.local/bin" ];

  # Belt-and-suspenders: hm-session-vars guards itself with a
  # "source once" flag (__HM_ZSH_SESS_VARS_SOURCED). A shell that
  # inherits a stale flag from before a rebuild skips the PATH export.
  # .zshrc runs unguarded for every interactive shell, so re-prepend here
  # (typeset -U path in the generated .zshrc dedupes).
  programs.zsh.initContent = ''
    export PATH="$HOME/.local/bin:$PATH"
    # Homebrew (Apple Silicon) — puts `brew` and its shims on PATH.
    [ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"

    # API secrets — file lives outside the repo, never checked in.
    [ -f ~/.zsh_secrets ] && source ~/.zsh_secrets

    # Ctrl-X Ctrl-E: edit the current command line in $EDITOR (nvim).
    # Built into bash, but zsh needs the widget loaded and bound.
    autoload -Uz edit-command-line
    zle -N edit-command-line
    bindkey '^x^e' edit-command-line

    # ── Home / End / Delete / word-nav ─────────────────────────────
    # home-manager's zsh module binds none of these, so out of the box
    # End/Home/Delete are dead keys. Bind both the CSI (normal-mode) and
    # SS3 (^[O…, application-mode) sequences so they work in bare wezterm
    # AND inside the herdr multiplexer, which may send either. We do NOT
    # toggle smkx/application mode, which would break the existing
    # ^[[A / ^[[B arrow + history-substring-search bindings below.
    bindkey '^[[H'    beginning-of-line   # Home
    bindkey '^[OH'    beginning-of-line   # Home (app mode)
    bindkey '^[[1~'   beginning-of-line   # Home (tmux/linux)
    bindkey '^[[F'    end-of-line         # End
    bindkey '^[OF'    end-of-line         # End (app mode)
    bindkey '^[[4~'   end-of-line         # End (tmux/linux)
    bindkey '^[[3~'   delete-char         # Delete (forward)
    bindkey '^[[3;5~' kill-word           # Ctrl-Delete
    bindkey '^[[1;5C' forward-word        # Ctrl-Right
    bindkey '^[[1;5D' backward-word       # Ctrl-Left
    bindkey '^[[1;3C' forward-word        # Alt-Right
    bindkey '^[[1;3D' backward-word       # Alt-Left
    # Also bind whatever this terminal's terminfo reports, as a fallback.
    zmodload zsh/terminfo 2>/dev/null
    [[ -n "''${terminfo[khome]}" ]] && bindkey "''${terminfo[khome]}" beginning-of-line
    [[ -n "''${terminfo[kend]}"  ]] && bindkey "''${terminfo[kend]}"  end-of-line
    [[ -n "''${terminfo[kdch1]}" ]] && bindkey "''${terminfo[kdch1]}" delete-char
  '';

  # Aliases ported from the old Bluefin machine — only those whose target
  # tools exist on macOS. Linux-desktop ones (flatpak, xdg-open,
  # ublue-fastfetch, linuxbrew) are intentionally dropped.
  programs.zsh.shellAliases = {
    g = "git";

    # eza (ls replacement) — replaces the auto-generated integration
    ls = "eza";
    ll = "eza -l --icons=auto --group-directories-first";
    la = "eza -a";
    lla = "eza -la";
    lt = "eza --tree";
    l1 = "eza -1";
    "l." = "eza -d .*";

    cat = "bat --style=plain --pager=never";

    # ugrep
    grep = "ug";
    egrep = "ug -E";
    fgrep = "ug -F";
    xzgrep = "ug -z";
    xzegrep = "ug -zE";
    xzfgrep = "ug -zF";

    # chafa terminal image preview
    img = "chafa -f symbols";
    imgs = "chafa -f sixels";
    imgx = "chafa -f iterm";

    py = "python3";
    py3 = "python3";

    # butane via podman (works on macOS)
    butane = ''podman run --rm --interactive --security-opt label=disable --volume "$PWD:/pwd" --workdir /pwd quay.io/coreos/butane:release'';

    top = "btop";
  };

  programs.home-manager.enable = true;
  # NOTE: Homebrew tap trust is handled in ../modules/homebrew.nix via a
  # system preActivation step — NOT here. home-manager can't manage
  # ~/.homebrew/trust.json (brew rejects a store symlink as an "insecure
  # trust store", and HM activation runs *after* `brew bundle` anyway).

  # ── Shell (zsh, matching the source machine's plugins) ─────────────
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true; # zsh-autosuggestions
    historySubstringSearch.enable = true; # zsh-history-substring-search
    history = {
      size = 100000;
      save = 100000;
      ignoreDups = true;
      share = true;
    };
  };

  programs.starship.enable = true;

  programs.atuin = {
    enable = true;
    flags = [ "--disable-up-arrow" ];
  };

  programs.zoxide.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # ── Core tools (installed + configured by home-manager) ────────────
  programs.git = {
    enable = true;
    package = pkgs.git.overrideAttrs (_old: {
      version = "2.56.1";
      src = pkgs.fetchurl {
        url = "https://www.kernel.org/pub/software/scm/git/git-2.56.1.tar.xz";
        hash = "sha256-8LC/iSZLm9LhxkA2PnUpZDmJ2nYoFgBHPFB0XNNKYH8=";
      };
      # Source build (no cache hit for a custom version): skip git's test
      # suite, which has sandbox-hostile tests (e.g. t1017 remote-object-info
      # fails on Linux).
      doInstallCheck = false;
      doCheck = false;
    });

    settings = {
      user = {
        name = "Carlos Munoz";
        email = "carlos@raredays.com";
      };
      core.editor = "vim"; # resolves to nvim via the vimAlias above
      help.autocorrect = 20;
      init.defaultBranch = "main";
      push.autoSetupRemote = true;
      # gh lives on PATH here (the old config hardcoded a linuxbrew path).
      # Empty first entry clears any inherited helper (e.g. osxkeychain).
      credential."https://github.com".helper = [ "" "!gh auth git-credential" ];
      credential."https://gist.github.com".helper = [ "" "!gh auth git-credential" ];
    };

    # DEPRECATED Ported from the old machine's ~/.gitconfig.
    #extraConfig = {
    #};

    # Alias block kept verbatim (byte-for-byte) so the log pretty-format
    # strings aren't mangled by Nix/INI re-escaping.
    includes = [{ path = "${config.home.homeDirectory}/.config/git/aliases.inc"; }];
  };

  # sketchybar config — live-editable symlink to the repo working copy
  # (edits + `sketchybar --reload` take effect with no rebuild). The bar
  # itself is started as a brew service; see modules/homebrew.nix.
  # macOS only — skipped on the NixOS dev VM.
  xdg.configFile."sketchybar" = lib.mkIf isDarwin {
    source = config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dev/nix-darwin/home/sketchybar";
  };

  xdg.configFile."git/aliases.inc".text = ''
    [alias]
    	st = status -s
    	ll = log --oneline --pretty=format:"%C(yellow)%h%Cred%d\\ %Creset%s%Cblue\\ [%cn]" --decorate --numstat
    	last = log -1 HEAD --stat
    	graph = log --oneline --graph --decorate
    	cm = commit -m
    	rv = remote -v
    	d = diff
    	dv = difftool -t vimdiff -y
    	gl = config --global -l
    	se = !git rev-list --all | xargs git grep -F
    	ls = log --pretty=format:"%C(yellow)%h%Cred%d\\ %Creset%s%Cblue\\ [%cn]" --decorate
    	lds = log --pretty=format:"%C(yellow)%h\\ %ad%Cred%d\\ %Creset%s%Cblue\\ [%cn]" --decorate --date=short
    	conflicts = diff --name-only --diff-filter=U
    	local-branches = !git branch -vv | cut -c 3- | awk '$3 !~/\\[/ { print $1 }'
    	recent-branches = !git branch --sort=-committerdate | head
    	authors = !git log --format='%aN <%aE>' | grep -v 'users.noreply.github.com' | sort -u --ignore-case
    	a = add
    	ap = add -p
    	aa = add .
    	ac = !git add -A && git commit -m
    	c = commit --verbose
    	ca = commit -a --verbose
    	cam = commit -a -m
    	m = commit --amend --verbose
    	co = checkout
    	cob = checkout -b
    	b = "!git for-each-ref --sort='-authordate' --format='%(authordate)%09%(objectname:short)%09%(refname)' refs/heads | sed -e 's-refs/heads/--'"
    	la = "!git config -l | grep alias | cut -c 7-"
    	save = !git add -A && git commit -m 'chore: commit save point'
    	undo = reset HEAD~1 --mixed
    	res = !git reset --hard
    	done = !git push origin HEAD
    	sw = switch
  '';

  programs.fzf = {
    enable = true;
    historyWidget.command = ""; # atuin owns Ctrl-R
  };
  programs.btop.enable = true;

  programs.bat.enable = true;
  programs.eza = {
    enable = true;
    enableZshIntegration = false; # l-family defined in shellAliases below
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;

    # LSP servers + formatters, wired via nvim-lspconfig and conform.nvim.
    extraPackages = with pkgs; [
      # Formatters
      nixpkgs-fmt # nix   (matches `nix fmt`)
      ruff # python (format + import sort)
      prettier # js/ts/json/css/yaml/markdown
      rustfmt # rust
      gofumpt
      gotools # go     (gotools provides goimports)
      shfmt # bash/sh/zsh
      stylua # lua

      # LSP servers
      pyright # python
      typescript-language-server # js/ts  (ts_ls)
      rust-analyzer # rust
      gopls # go
      bash-language-server # bash/sh/zsh
      lua-language-server # lua
    ];

    plugins = with pkgs.vimPlugins; [
      conform-nvim
      nvim-lspconfig
      # Completion
      nvim-cmp
      cmp-nvim-lsp
      cmp-buffer
      cmp-path
      # Syntax (grammars precompiled into the store; built-in runtime handles them)
      nvim-treesitter.withAllGrammars
    ];

    initLua = ''
      -- ── Formatters (conform.nvim) ──────────────────────────────────
      require("conform").setup({
        formatters_by_ft = {
          nix            = { "nixpkgs_fmt" },
          python         = { "ruff_organize_imports", "ruff_format" },
          javascript     = { "prettier" },
          javascriptreact = { "prettier" },
          typescript     = { "prettier" },
          typescriptreact = { "prettier" },
          json           = { "prettier" },
          jsonc          = { "prettier" },
          css            = { "prettier" },
          html           = { "prettier" },
          yaml           = { "prettier" },
          markdown       = { "prettier" },
          rust           = { "rustfmt" },
          go             = { "goimports", "gofumpt" },
          sh             = { "shfmt" },
          bash           = { "shfmt" },
          zsh            = { "shfmt" },
          lua            = { "stylua" },
        },
        format_on_save = { timeout_ms = 2000, lsp_fallback = true },
      })

      -- ── LSP (Neovim 0.11+ native API; configs from nvim-lspconfig) ──
      -- Advertise nvim-cmp's completion capabilities to every server.
      vim.lsp.config("*", {
        capabilities = require("cmp_nvim_lsp").default_capabilities(),
      })

      vim.lsp.enable({
        "pyright",
        "ts_ls",
        "rust_analyzer",
        "gopls",
        "bashls",
        "lua_ls",
      })

      -- Buffer-local LSP keymaps once a server attaches.
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          local opts = { buffer = ev.buf }
          vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
          vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
          vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
          vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
          vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
          vim.keymap.set("n", "[d", function() vim.diagnostic.jump({ count = -1 }) end, opts)
          vim.keymap.set("n", "]d", function() vim.diagnostic.jump({ count = 1 }) end, opts)
        end,
      })

      -- ── Completion (nvim-cmp) ──────────────────────────────────────
      local cmp = require("cmp")
      cmp.setup({
        snippet = {
          expand = function(args) vim.snippet.expand(args.body) end,
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<CR>"]      = cmp.mapping.confirm({ select = false }),
          ["<C-e>"]     = cmp.mapping.abort(),
          ["<Tab>"]     = cmp.mapping.select_next_item(),
          ["<S-Tab>"]   = cmp.mapping.select_prev_item(),
          ["<C-b>"]     = cmp.mapping.scroll_docs(-4),
          ["<C-f>"]     = cmp.mapping.scroll_docs(4),
        }),
        sources = cmp.config.sources(
          { { name = "nvim_lsp" }, { name = "path" } },
          { { name = "buffer" } }
        ),
      })

      -- ── Syntax highlighting (built-in treesitter runtime) ──────────
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          pcall(vim.treesitter.start, args.buf)
        end,
      })
    '';
  };

  # ── Version manager — matches source: node 22.11.0 ─────────────────
  programs.mise = {
    enable = true;
    # Pinned to 22.11.0: ajenda-mosaic's pre-push hook rejects newer Node
    # (Vitest workers OOM on unsupported releases). Bump only if that lifts.
    globalConfig.tools.node = "22.11.0";
    # Use the default pkgs.mise — it's now prebuilt in the binary cache.
    # (Previously overrode doCheck to build from source; that override forced
    # a cache miss and, on newer mise, a broken source build. No longer needed.)
  };


  # ── Not packaged in nix — run once after the first `switch` ────────
  # Node globals (the source had these via npm -g):
  #   corepack enable
  #   npm i -g pnpm vercel @earendil-works/pi-coding-agent
  # Rust:
  #   rustup default stable && cargo install recon
}
