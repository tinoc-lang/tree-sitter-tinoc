; Comments
(line_comment) @comment.line
(block_comment) @comment.block

; Keys
(pair
  key: (identifier) @variable.other.member)

(pair
  key: (string) @variable.other.member)

; Top-level manifest sections (tinoc.tncc & tinoc.lock)
((pair
  key: (identifier) @keyword)
  (#any-of? @keyword "package" "build" "deps" "dev_deps" "workspace" "fmt" "lint" "profiles" "packages"))

; Values & Literals
(string) @string
(escape_sequence) @constant.character.escape
(integer) @constant.numeric.integer
(float) @constant.numeric.float
(boolean) @constant.builtin.boolean
(null) @constant.builtin

; Punctuation
[
  "{"
  "}"
  "["
  "]"
] @punctuation.bracket

[
  ":"
  ","
] @punctuation.delimiter
