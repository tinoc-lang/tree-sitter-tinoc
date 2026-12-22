; Scopes
[
  (source_file)
  (proc_declaration)
  (struct_declaration)
  (union_declaration)
  (enum_declaration)
  (type_alias)
  (block)
  (for_statement)
  (when_for_statement)
  (switch_arm)
  (errdefer_statement)
  (catch_expression)
] @local.scope

; Definitions
(proc_declaration name: (identifier) @local.definition.function)
(receiver_parameter name: (identifier) @local.definition.variable.parameter)
(parameter name: (identifier) @local.definition.variable.parameter)
(variadic_pack_parameter name: (identifier) @local.definition.variable.parameter)
(generic_parameter name: (identifier) @local.definition.type)
(var_declaration name: (identifier) @local.definition.variable)
(for_capture (identifier) @local.definition.variable)
(errdefer_statement capture: (identifier) @local.definition.variable)
(catch_expression capture: (identifier) @local.definition.variable)
(struct_declaration name: (identifier) @local.definition.type)
(union_declaration name: (identifier) @local.definition.type)
(enum_declaration name: (identifier) @local.definition.type)
(enum_variant name: (identifier) @local.definition.constant)
(type_alias name: (identifier) @local.definition.type)
(import_declaration alias: (identifier) @local.definition.namespace)
(import_group_item alias: (identifier) @local.definition.namespace)
(import_symbol name: (identifier) @local.definition.import)
(import_symbol alias: (identifier) @local.definition.import)
(extern_import_declaration namespace: (identifier) @local.definition.namespace)

; References
(identifier) @local.reference
