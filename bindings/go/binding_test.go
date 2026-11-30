package tree_sitter_tinoc_test

import (
	"testing"

	tree_sitter "github.com/tree-sitter/go-tree-sitter"
	tree_sitter_tinoc "github.com/tree-sitter/tree-sitter-tinoc/bindings/go"
)

func TestCanLoadGrammar(t *testing.T) {
	language := tree_sitter.NewLanguage(tree_sitter_tinoc.Language())
	if language == nil {
		t.Errorf("Error loading Tinoc grammar")
	}
}
