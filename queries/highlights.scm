; ============================================================================
; Fallback identifier (MUST stay at the top — Helix lets later rules win)
; ============================================================================
(identifier) @variable

; Comments
(module_doc_comment) @comment.line.documentation
(doc_comment) @comment.line.documentation
(line_comment) @comment.line
(block_comment) @comment.block

; ============================================================================
; Constants (ALL_CAPS convention — before types so `WINDOW`/`FILE` stay @type)
; ============================================================================
((identifier) @constant
  (#match? @constant "^[A-Z][A-Z0-9_]+$"))

(var_declaration
  kind: "const"
  name: (identifier) @constant)

; ============================================================================
; Keywords & Modifiers
; ============================================================================
(visibility) @keyword.storage.modifier

[
  "extern"
  "mut"
  "raw"
] @keyword.storage.modifier

[
  "let"
  "const"
  "struct"
  "union"
  "enum"
  "type"
] @keyword.storage.type

"proc" @keyword.function

[
  "import"
  "as"
] @keyword.control.import

[
  "if"
  "else"
  "when"
  "switch"
] @keyword.control.conditional

"where" @keyword.control

[
  "for"
  "while"
  "loop"
  "break"
  "continue"
] @keyword.control.repeat

"return" @keyword.control.return

[
  "defer"
  "errdefer"
  "try"
  "catch"
] @keyword.control.exception

[
  "and"
  "or"
] @keyword.operator

; ============================================================================
; Types, Generics & Namespaces
; ============================================================================
(primitive_type) @type.builtin
(type_identifier (identifier) @type)

(qualified_type
  module: (identifier) @namespace
  name: (identifier) @type)

(struct_declaration name: (identifier) @type)
(union_declaration name: (identifier) @type)
(enum_declaration name: (identifier) @type)
(enum_declaration backing_type: "error" @type.builtin)
((enum_declaration
  backing_type: (type_identifier (identifier) @type.builtin))
  (#eq? @type.builtin "error"))
(type_alias name: (identifier) @type)

; Generic parameters & values ($T, $N)
(generic_parameter
  "$" @punctuation.special
  name: (identifier) @type.parameter)

(generic_type_parameter
  "$" @punctuation.special
  name: (identifier) @type.parameter)

(generic_value
  "$" @punctuation.special
  name: (identifier) @type.parameter)

; Enum variants
(enum_variant name: (identifier) @type.enum.variant)
(enum_literal variant: (identifier) @type.enum.variant)

; Imports & namespaces
(import_path (identifier) @namespace)
(import_path "pkg" @keyword.control.import)
(import_declaration "..." @punctuation.delimiter)
(import_path "..." @punctuation.delimiter)
(import_declaration alias: (identifier) @namespace)
(import_group_item alias: (identifier) @namespace)
(extern_import_declaration namespace: (identifier) @namespace)
(system_header) @string.special.path

(import_symbol name: (identifier) @variable)
(import_symbol alias: (identifier) @variable)

((import_symbol name: (identifier) @type)
  (#match? @type "^[A-Z]"))

((import_symbol name: (identifier) @constant)
  (#match? @constant "^[A-Z][A-Z0-9_]+$"))

((import_symbol name: (identifier) @keyword.control.import)
  (#eq? @keyword.control.import "self"))

((import_symbol
  name: (identifier) @_self
  alias: (identifier) @namespace)
  (#eq? @_self "self"))

; ============================================================================
; Parameters, Receivers, Captures & Fields
; ============================================================================
(parameter name: (identifier) @variable.parameter)
(receiver_parameter name: (identifier) @variable.parameter)
(for_capture (identifier) @variable.parameter)
(errdefer_statement capture: (identifier) @variable.parameter)
(catch_expression capture: (identifier) @variable.parameter)
(variadic_pack_parameter
  name: (identifier) @variable.parameter
  "..." @punctuation.special)
(variadic_parameter) @punctuation.special
(spread_argument "..." @punctuation.special)

(field_declaration name: (identifier) @variable.other.member)
(field_initializer name: (identifier) @variable.other.member)
(field_expression field: (identifier) @variable.other.member)

; ============================================================================
; Functions, Associated/Receiver Methods, Builtins & Tags (AFTER fields)
; ============================================================================
(proc_declaration name: (identifier) @function)
(proc_declaration
  receiver: (receiver_parameter)
  name: (identifier) @function.method)
(proc_declaration
  owner: (type_identifier (identifier) @type)
  name: (identifier) @function.method)

(call_expression
  function: (primary_expression
    (identifier) @function))

(call_expression
  function: (postfix_expression
    (field_expression
      field: (identifier) @function.method)))

; Type-qualified associated calls (e.g. Vec2.new(), Option(i32).some())
((call_expression
  function: (postfix_expression
    (field_expression
      object: (primary_expression
        (identifier) @type)
      field: (identifier) @function.method)))
  (#match? @type "^[A-Z]"))

; Builtins (@cast, @bit_cast, @size_of, @is_int, @has_field, @compile_error, ...)
(type_builtin_call
  "@" @function.builtin
  name: _ @function.builtin)

(builtin_call
  "@" @function.builtin
  name: (identifier) @function.builtin)

; Tags (#link, #cname, #c_struct, #align, #export, #test)
(tag
  "#" @keyword.directive
  name: (identifier) @keyword.directive)

; ============================================================================
; Literals
; ============================================================================
(integer_literal) @constant.numeric.integer
(float_literal) @constant.numeric.float
(boolean_literal) @constant.builtin.boolean
(null_literal) @constant.builtin
(string_literal) @string
(char_literal) @constant.character
(escape_sequence) @constant.character.escape

; ============================================================================
; Operators & Punctuation
; ============================================================================
[
  "+"
  "++"
  "-"
  "*"
  "/"
  "%"
  "&"
  "|"
  "^"
  "~"
  "!"
  "<<"
  ">>"
  "=="
  "!="
  "<"
  "<="
  ">"
  ">="
  "="
  ".="
  "+="
  "-="
  "*="
  "/="
  "%="
  "&="
  "^="
  "|="
  "<<="
  ">>="
  ".*"
  ".&"
  ".."
  "..="
  "->"
  "=>"
] @operator

[
  "("
  ")"
  "["
  "]"
  "{"
  "}"
] @punctuation.bracket

[
  ","
  ";"
  ":"
  "."
] @punctuation.delimiter
