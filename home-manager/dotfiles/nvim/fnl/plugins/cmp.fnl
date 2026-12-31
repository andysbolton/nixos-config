(import-macros {: tx} :macros)

[(tx :hrsh7th/nvim-cmp
     {:event [:InsertEnter :CmdlineEnter]
      :dependencies [:hrsh7th/cmp-nvim-lsp
                     :hrsh7th/cmp-buffer
                     :hrsh7th/cmp-path
                     :hrsh7th/cmp-cmdline
                     :hrsh7th/nvim-cmp
                     :saadparwaiz1/cmp_luasnip
                     (tx :L3MON4D3/LuaSnip
                         {:version :v2.*
                          :build "make install_jsregexp"
                          :dependencies [:rafamadriz/friendly-snippets]})]
      :config (fn []
                (let [cmp (require :cmp)
                      snip-loader (require :luasnip.loaders.from_vscode)
                      luasnip (require :luasnip)]
                  (luasnip.config.setup {})
                  ;; friendly-snippets only maps its JS snippets (incl. describe/it) to javascript
                  (luasnip.filetype_extend :typescript [:javascript])
                  (snip-loader.lazy_load)
                  (cmp.setup {:snippet {:expand #(luasnip.lsp_expand $1.body)}
                              ;; highlight the first item, so <CR> accepts it right away
                              :completion {:completeopt "menu,menuone,noinsert"}
                              :window {:completion (cmp.config.window.bordered)
                                       :documentation (cmp.config.window.bordered)}
                              :mapping (cmp.mapping.preset.insert {;; like the preset, but highlight without inserting the text
                                                                   :<C-n> (cmp.mapping #(if (cmp.visible)
                                                                                            (cmp.select_next_item {:behavior cmp.SelectBehavior.Select})
                                                                                            (cmp.complete)))
                                                                   :<C-p> (cmp.mapping #(if (cmp.visible)
                                                                                            (cmp.select_prev_item {:behavior cmp.SelectBehavior.Select})
                                                                                            (cmp.complete)))
                                                                   :<C-e> (cmp.mapping.abort)
                                                                   :<CR> (cmp.mapping (fn [fallback]
                                                                                        (let [entry (cmp.get_selected_entry)]
                                                                                          (if entry
                                                                                              (if (cmp.visible)
                                                                                                  (if (luasnip.expandable)
                                                                                                      (luasnip.expand)
                                                                                                      (cmp.confirm {:select true})))
                                                                                              (fallback)))))
                                                                   :<Tab> (cmp.mapping (fn [fallback]
                                                                                         (if (luasnip.locally_jumpable 1)
                                                                                             (luasnip.jump 1)
                                                                                             (fallback)))
                                                                                       [:i
                                                                                        :s])
                                                                   :<S-Tab> (cmp.mapping (fn [fallback]
                                                                                           (if (luasnip.locally_jumpable -1)
                                                                                               (luasnip.jump -1)
                                                                                               (fallback)))
                                                                                         [:i
                                                                                          :s])})
                              :sources (cmp.config.sources [{:name :nvim_lsp}
                                                            {:name :luasnip}
                                                            {:name :path}
                                                            {:name :codecompanion}]
                                                           [{:name :buffer}])})
                  (cmp.setup.cmdline ["/" "?"]
                                     {:mapping (cmp.mapping.preset.cmdline)
                                      :sources [{:name :buffer}]})
                  (cmp.setup.cmdline ":"
                                     {:mapping (cmp.mapping.preset.cmdline)
                                      :sources (cmp.config.sources [{:name :path}]
                                                                   [{:name :cmdline}])})))})]
