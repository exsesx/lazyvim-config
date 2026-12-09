local motions = { "[-", "[+", "[=", "]-", "]+", "]=", "[%", "]%" }

return {
  "jeetsukumaran/vim-indentwise",
  keys = vim.tbl_map(function(lhs)
    return { lhs, mode = { "n", "x", "o" } }
  end, motions),
}
