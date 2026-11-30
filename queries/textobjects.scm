; Functions (maf / mif)
(proc_declaration
  body: (block) @function.inside) @function.outer

; Types: structs, unions, enums (mac / mic)
(struct_declaration) @class.outer
(union_declaration) @class.outer
(enum_declaration) @class.outer

; Parameters & arguments (maa / mia)
(parameter) @parameter.inside
(variadic_parameter) @parameter.inside

(argument_list
  (_) @parameter.inside)

; Struct / enum entries
(field_declaration) @entry.outer
(field_initializer) @entry.outer
(enum_variant) @entry.outer

; Comments (m/c)
(line_comment) @comment.inside
(line_comment)+ @comment.outer
(block_comment) @comment.inside
(block_comment) @comment.outer
