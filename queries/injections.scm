([(module_doc_comment) (doc_comment)] @injection.content
  (#set! injection.language "markdown"))

([(line_comment) (block_comment)] @injection.content
  (#set! injection.language "comment"))
