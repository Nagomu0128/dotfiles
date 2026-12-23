local augroup = vim.api.nvim_create_augroup
local autocmd = vim.api.nvim_create_autocmd

-- コピー(yank)時にハイライトする
autocmd('TextYankPost', {
  group = augroup('highlight-yank', { clear = true }),
  callback = function()
    vim.highlight.on_yank({ timeout = 200 })
  end,
})

-- 前回の編集位置にカーソルを復元
autocmd('BufReadPost', {
  group = augroup('restore-cursor', { clear = true }),
  callback = function()
    local mark = vim.api.nvim_buf_get_mark(0, '"')
    local lines = vim.api.nvim_buf_line_count(0)
    if mark[1] > 0 and mark[1] <= lines then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- 保存時に末尾の余分な空白を削除
autocmd('BufWritePre', {
  group = augroup('trim-trailing-whitespace', { clear = true }),
  pattern = '*',
  command = [[%s/\s\+$//e]],
})

-- 編集したら自動保存 (挿入モードを抜けた / ノーマルモードで変更した / 別バッファ・別アプリへ移った時)
-- noautocmd で書き込むので、自動保存ではフォーマット (conform) や末尾空白削除は走らない。
-- 整形したいときは従来どおり :w (<leader>w) で保存する。
autocmd({ 'InsertLeave', 'TextChanged', 'BufLeave', 'FocusLost' }, {
  group = augroup('auto-save', { clear = true }),
  callback = function(ev)
    local buf = ev.buf
    if not vim.api.nvim_buf_is_valid(buf) then return end
    local bo = vim.bo[buf]
    if bo.buftype ~= '' or not bo.modifiable or bo.readonly or not bo.modified then return end
    local name = vim.api.nvim_buf_get_name(buf)
    if name == '' or vim.fn.filereadable(name) == 0 then return end
    vim.api.nvim_buf_call(buf, function()
      vim.cmd('silent! noautocmd update')
    end)
  end,
})
