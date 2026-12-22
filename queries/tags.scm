; Definitions
(proc_declaration
  !receiver
  !owner
  name: (identifier) @name) @definition.function

(proc_declaration
  receiver: (receiver_parameter)
  name: (identifier) @name) @definition.method

(proc_declaration
  owner: (type_identifier)
  name: (identifier) @name) @definition.method

(struct_declaration
  name: (identifier) @name) @definition.class

(union_declaration
  name: (identifier) @name) @definition.class

(enum_declaration
  name: (identifier) @name) @definition.class

(type_alias
  name: (identifier) @name) @definition.type

(var_declaration
  kind: "const"
  name: (identifier) @name) @definition.constant

; References
(call_expression
  function: (primary_expression
    (identifier) @name)) @reference.call

(call_expression
  function: (postfix_expression
    (field_expression
      field: (identifier) @name))) @reference.call

(type_identifier
  (identifier) @name) @reference.type
