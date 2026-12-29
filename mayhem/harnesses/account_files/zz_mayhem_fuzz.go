package repository

import (
	"os"
	"path/filepath"
)

// Mayhem harness (copied into this package by mayhem/build.sh; not part of upstream).
// The input is the content of one account/*.bean file; it is parsed for open/close directives.
func Fuzz(data []byte) int {
	root, err := os.MkdirTemp("", "mayhem-acc-")
	if err != nil {
		panic(err)
	}
	defer os.RemoveAll(root)
	if err := os.MkdirAll(filepath.Join(root, "account"), 0o755); err != nil {
		panic(err)
	}
	if err := os.WriteFile(filepath.Join(root, "account", "a.bean"), data, 0o644); err != nil {
		panic(err)
	}
	ReadAccountFiles(root)
	return 0
}
