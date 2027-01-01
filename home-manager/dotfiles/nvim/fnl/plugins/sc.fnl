(import-macros {: tx} :macros)

[(tx :davidgranstrom/scnvim
     {:ft :supercollider
      :config (fn []
                (let [scnvim (require :scnvim)
                      map scnvim.map
                      map-expr scnvim.map_expr]
                  (set vim.env.QT_QPA_PLATFORM :offscreen)
                  (scnvim.setup {:keymaps {:<M-e> (map :editor.send_line
                                                       ["i" "n"])
                                           :<C-e> [(map :editor.send_block
                                                        ["i" "n"])
                                                   (map :editor.send_selection
                                                        ["x"])]
                                           :<CR> (map :postwin.toggle)
                                           :<M-CR> (map :postwin.toggle ["i"])
                                           :<M-L> (map :postwin.clear ["n" "i"])
                                           :<C-k> (map :signature.show
                                                       ["n" "i"])
                                           :<F12> (map :sclang.hard_stop
                                                       ["n" "x" "i"])
                                           :<leader>st (map :sclang.start)
                                           :<leader>sk (map :sclang.recompile)
                                           :<F1> (map-expr :s.boot)
                                           :<F2> (map-expr :s.meter)}})))})]
