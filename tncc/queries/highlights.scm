; Comments
(line_comment) @comment.line
(block_comment) @comment.block

; Keys
(pair
  key: (identifier) @variable.other.member)

(pair
  key: (string) @variable.other.member)

; Top-level manifest sections (tinoc.tncc Phases 1-6 & tinoc.lock)
((pair
  key: (identifier) @keyword)
  (#any-of? @keyword
    "package"
    "lib"
    "bins"
    "examples"
    "build"
    "profiles"
    "features"
    "target"
    "fmt"
    "test"
    "deps"
    "workspace"
    "version"
    "packages"))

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
