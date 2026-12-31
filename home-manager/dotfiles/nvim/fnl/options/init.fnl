(set vim.o.hlsearch true)

(set vim.wo.number true)
(set vim.wo.relativenumber true)

;; Enable mouse mode
(set vim.o.mouse :a)

;; Save in place, so LSP file watchers see "changed" rather than delete + create.
(set vim.o.backupcopy :yes)

;; Sync clipboard between OS and Neovim.
(set vim.o.clipboard :unnamedplus)

;; Over SSH, lemonade reaches the local clipboard through the RemoteForward on its default port.
(when (or (os.getenv :SSH_TTY) (os.getenv :SSH_CONNECTION))
  (set vim.g.clipboard :lemonade))

;; Open file:// URIs in this nvim instead of xdg-open.
(let [system-open vim.ui.open]
  (set vim.ui.open (fn [path opt]
                     (let [(uri frag) (path:match "^(file://[^#]*)#?(.*)$")]
                       (if uri
                           ;; #L42, #42, #L42,5 and URL-encoded #L42%2C5 (ts_ls)
                           (let [(line col) (: (vim.uri_decode frag) :match
                                               "^L?(%d*),?(%d*)")]
                             (when (not= (. (vim.api.nvim_win_get_config 0)
                                            :relative)
                                         "")
                               (vim.api.nvim_win_close 0 false))
                             (vim.cmd.edit (vim.fn.fnameescape (vim.uri_to_fname uri)))
                             (when (not= line "")
                               (vim.api.nvim_win_set_cursor 0
                                                            [(tonumber line)
                                                             (math.max 0
                                                                       (- (or (tonumber col)
                                                                              1)
                                                                          1))]))
                             nil)
                           (system-open path opt))))))

;; Enable break indent
(set vim.o.breakindent true)

(set vim.o.guicursor
     (.. vim.o.guicursor ",a:blinkwait700-blinkoff400-blinkon250"))

;; Save undo history
(set vim.o.undofile true)

;; Case insensitive searching UNLESS /C or capital in search
(set vim.o.ignorecase true)
(set vim.o.smartcase true)

(set vim.wo.signcolumn "auto:2")

;; Decrease update time
(set vim.o.updatetime 250)
(set vim.o.timeout true)
(set vim.o.timeoutlen 500)

;; Set completeopt to have a better completion experience
(set vim.o.completeopt "menuone,noselect")

(set vim.o.termguicolors true)

;; Split to below and right by default
(set vim.o.splitbelow true)
(set vim.o.splitright true)

(set vim.o.tabstop 4)
(set vim.o.shiftwidth 4)
(set vim.o.softtabstop 4)
(set vim.o.expandtab true)

(set vim.o.foldmethod "expr")
(set vim.o.foldexpr "v:lua.vim.treesitter.foldexpr()")
(set vim.o.foldlevelstart 99)
(set vim.o.foldcolumn "1")

(set vim.o.autoread true)

; I should move this out of this file.
(vim.api.nvim_create_autocmd [:BufEnter :CursorHold :CursorHoldI :FocusGained]
                             {:pattern ["*"]
                              :callback (fn []
                                          (when (and (not= (vim.fn.mode) :c)
                                                     (not= vim.bo.buftype
                                                           :nofile))
                                            (vim.cmd :checktime)))
                              :desc "Reload buffer on focus/hold unless in command-line window"})

(set vim.opt.list true)
(vim.opt.listchars:append {:extends "›"
                           :precedes "‹"
                           :eol "⏎"
                           :trail "·"
                           :nbsp "⎵"
                           :space " "})

(set vim.o.scrolloff 1)
(set vim.o.sidescrolloff 2)
(vim.opt.display:append :truncate)

(set vim.o.mousemoveevent true)

(set vim.fileformats :unix)

(set vim.o.showmode false)

(set vim.o.laststatus 3)
