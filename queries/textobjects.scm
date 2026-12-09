; Functions (maf / mif)
(proc_declaration
  body: (block) @function.inside) @function.around

; Types: structs, unions, enums (mac)
(struct_declaration) @class.around
(union_declaration) @class.around
(enum_declaration) @class.around

; Parameters & arguments (maa / mia)
(parameter) @parameter.inside
(generic_parameter) @parameter.inside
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
(doc_comment) @comment.inside
(doc_comment)+ @comment.around
(line_comment) @comment.inside
(line_comment)+ @comment.around
(block_comment) @comment.inside
(block_comment)+ @comment.around
