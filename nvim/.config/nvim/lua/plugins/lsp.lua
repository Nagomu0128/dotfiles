return {
  {
    'williamboman/mason.nvim',
    cmd = 'Mason',
    opts = {},
  },
  {
    'williamboman/mason-lspconfig.nvim',
    dependencies = { 'williamboman/mason.nvim' },
    opts = {
      -- Mason 上の名前 (lspconfig の server 名と異なる場合があるため明示)
      ensure_installed = {
        'ts_ls',      -- TypeScript / JavaScript
        'pyright',    -- Python
        'ruff',       -- Python linter/formatter (LSP経由)
        'lua_ls',     -- Lua
        'gopls',      -- Go
        'terraformls',-- Terraform / HCL
        'jsonls',     -- JSON
        'yamlls',     -- YAML
        'taplo',      -- TOML
        'bashls',     -- Shell script
        'marksman',   -- Markdown
        'sqls',       -- SQL (PostgreSQL 等。DB接続でテーブル/カラム補完)
      },
      -- インストール済みサーバーを自動で vim.lsp.enable() する。
      -- stylua は --lsp モードを持つが conform.nvim 経由で使うため除外
      automatic_enable = { exclude = { 'stylua' } },
    },
  },
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      'williamboman/mason-lspconfig.nvim',
      'hrsh7th/cmp-nvim-lsp',
    },
    config = function()
      -- Neovim 0.11+ の新API (vim.lsp.config/enable) を使用。
      -- nvim-lspconfig は各サーバーのデフォルト定義を提供するだけで、
      -- require('lspconfig')[name].setup{} は非推奨 (:help lspconfig-nvim-0.11)
      local capabilities = require('cmp_nvim_lsp').default_capabilities()

      -- 診断アイコン
      vim.diagnostic.config({
        virtual_text = { prefix = '●' },
        severity_sort = true,
      })

      -- LSP アタッチ時のキーマップ
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc)
            vim.keymap.set('n', keys, func, { buffer = event.buf, desc = desc })
          end
          map('gd', vim.lsp.buf.definition, '定義へジャンプ')
          map('gr', vim.lsp.buf.references, '参照を検索')
          map('gI', vim.lsp.buf.implementation, '実装へジャンプ')
          map('K', vim.lsp.buf.hover, 'ホバー情報')
          map('<leader>rn', vim.lsp.buf.rename, 'リネーム')
          map('<leader>ca', vim.lsp.buf.code_action, 'コードアクション')
          map('<leader>D', vim.lsp.buf.type_definition, '型定義へジャンプ')
        end,
      })

      -- 全サーバー共通のデフォルト設定
      vim.lsp.config('*', { capabilities = capabilities })

      -- sqls は DB に接続してテーブル/カラムを補完する。
      -- 接続情報は認証情報を含むためこの設定ファイルには書かず、
      -- 以下のどちらかに置く (プロジェクト側が優先):
      --   1. <プロジェクトルート>/.sqls/config.yml
      --   2. ~/.config/sqls/config.yml
      -- 例 (PostgreSQL):
      --   lowercaseKeywords: false
      --   connections:
      --     - alias: local-pg
      --       driver: postgresql
      --       dataSourceName: host=127.0.0.1 port=5432 user=postgres password=postgres dbname=postgres sslmode=disable
      -- 接続情報が無くてもキーワード補完とフォーマットは動作する。

      vim.lsp.config('gopls', {
        settings = { gopls = { gofumpt = true } },
      })

      vim.lsp.config('lua_ls', {
        settings = {
          Lua = {
            runtime = { version = 'LuaJIT' },
            diagnostics = { globals = { 'vim' } },
            workspace = {
              library = vim.api.nvim_get_runtime_file('', true),
              checkThirdParty = false,
            },
            telemetry = { enable = false },
          },
        },
      })

      -- TypeScript 7 (Go 製ネイティブ移植版) は tsserver.js を同梱しないため、
      -- ts_ls (typescript-language-server) から使えない。放置すると ts_ls は
      -- 警告だけ出して Mason 同梱の古い TypeScript に黙ってフォールバックし、
      -- プロジェクトの型定義と食い違った補完になる。
      -- TS7 のプロジェクトでは公式の tsc LSP (`tsc --lsp`) を使い、ts_ls は attach させない。
      -- TS6 以下、またはローカルに typescript が無いプロジェクトは従来どおり ts_ls。
      local function workspace_ts_is_native(root)
        if not root then
          return false
        end
        local ts_lib = vim.fs.joinpath(root, 'node_modules', 'typescript', 'lib')
        -- ローカルに typescript が無ければ ts_ls のバンドル版で問題ない
        if not vim.uv.fs_stat(ts_lib) then
          return false
        end
        return vim.uv.fs_stat(vim.fs.joinpath(ts_lib, 'tsserver.js')) == nil
      end

      -- lspconfig 既定の root 判定 (deno 除外・monorepo 対応) はそのまま活かし、
      -- 決まった root が TS7 のときだけ on_dir を呼ばず attach を見送る
      local ts_ls_root_dir = vim.lsp.config.ts_ls.root_dir
      vim.lsp.config('ts_ls', {
        root_dir = function(bufnr, on_dir)
          ts_ls_root_dir(bufnr, function(dir)
            if workspace_ts_is_native(dir) then
              return
            end
            on_dir(dir)
          end)
        end,
      })

      -- tsc は Mason 管理外 (プロジェクトの node_modules を使う) なので明示的に有効化。
      -- --lsp を持たない TS6 以下しか無いプロジェクトでは lspconfig 側が attach を見送る。
      vim.lsp.enable('tsc')

      -- サーバーの有効化自体は mason-lspconfig の automatic_enable が行う
    end,
  },
}
