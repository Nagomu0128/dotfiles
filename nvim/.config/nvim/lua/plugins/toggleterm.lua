-- ターミナルをワンキーで表示/非表示する。
-- https://github.com/akinsho/toggleterm.nvim
return {
  'akinsho/toggleterm.nvim',
  version = '*',
  cmd = { 'ToggleTerm', 'TermExec' },
  opts = {
    open_mapping = '<A-t>', -- Option+t: ノーマル/挿入/ターミナルモードのどこからでもトグル
    direction = 'float',
    float_opts = { border = 'curved' },
    size = function(term)
      if term.direction == 'horizontal' then
        return 15
      elseif term.direction == 'vertical' then
        return math.floor(vim.o.columns * 0.4)
      end
    end,
  },
  keys = {
    { '<A-t>', desc = 'ターミナルをトグル' },
    { '<leader>tf', '<cmd>ToggleTerm direction=float<CR>', desc = 'ターミナル (フロート)' },
    { '<leader>th', '<cmd>ToggleTerm direction=horizontal<CR>', desc = 'ターミナル (下)' },
    { '<leader>tv', '<cmd>ToggleTerm direction=vertical<CR>', desc = 'ターミナル (右)' },
  },
  init = function()
    -- ターミナル内で Esc 2回でノーマルモードへ
    vim.api.nvim_create_autocmd('TermOpen', {
      pattern = 'term://*toggleterm#*',
      callback = function(ev)
        vim.keymap.set('t', '<Esc><Esc>', [[<C-\><C-n>]], { buffer = ev.buf, desc = 'ノーマルモードへ' })
      end,
    })
  end,
}
