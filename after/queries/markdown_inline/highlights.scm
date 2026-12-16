; extends

((shortcut_link
  "[" @noconceal @markup
  (link_text) @markup @_label
  "]" @noconceal @markup)
  (#not-lua-match? @_label "^[-~>?]$")
  (#not-lua-match? @_label "^[!^]"))
