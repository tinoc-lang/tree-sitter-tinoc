; Scopes
[
  (source_file)
  (proc_declaration)
  (block)
  (for_statement)
  (switch_arm)
] @local.scope

; Definitions
(proc_declaration name: (identifier) @local.definition.function)
(parameter name: (identifier) @local.definition.variable.parameter)
(var_declaration name: (identifier) @local.definition.variable)
(for_capture (identifier) @local.definition.variable)
(struct_declaration name: (identifier) @local.definition.type)
(union_declaration name: (identifier) @local.definition.type)
(enum_declaration name: (identifier) @local.definition.type)
(type_alias name: (identifier) @local.definition.type)

; References
(identifier) @local.reference
