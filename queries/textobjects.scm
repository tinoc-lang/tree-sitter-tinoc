; Functions (maf / mif)
(proc_declaration) @function.around

(proc_declaration
  body: (block) @function.inside)

; Unit tests (#test procs — Helix mat / mit)
((proc_declaration
  (tag
    name: (identifier) @_tag)
  body: (block) @test.inside) @test.around
  (#eq? @_tag "test"))

; Types: structs, unions, enums (mac / mic)
(struct_declaration) @class.around
(struct_declaration
  "{"
  (_)* @class.inside
  "}")

(union_declaration) @class.around
(union_declaration
  "{"
  (_)* @class.inside
  "}")

(enum_declaration) @class.around
(enum_declaration
  "{"
  (_)* @class.inside
  "}")

; Parameters & arguments (maa / mia)
(receiver_parameter) @parameter.inside
(parameter) @parameter.inside
(generic_parameter) @parameter.inside
(variadic_pack_parameter) @parameter.inside
(variadic_parameter) @parameter.inside

(argument_list
  (_) @parameter.inside)

(type_argument_list
  (_) @parameter.inside)

; Struct / enum entries
(field_declaration) @entry.around
(field_initializer) @entry.around
(enum_variant) @entry.around

; Comments (m/c)
(module_doc_comment) @comment.inside
(module_doc_comment)+ @comment.around
(doc_comment) @comment.inside
(doc_comment)+ @comment.around
(line_comment) @comment.inside
(line_comment)+ @comment.around
(block_comment) @comment.inside
(block_comment)+ @comment.around
