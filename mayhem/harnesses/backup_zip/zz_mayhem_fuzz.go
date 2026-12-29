package repository

import (
	"bytes"
	"os"
)

// Mayhem harness (copied into this package by mayhem/build.sh; not part of upstream).
// The input is an uploaded ledger backup ZIP: extract it into a fresh temp dir, then locate the
// ledger root and read its account files. The temp dir is removed after every input.
func Fuzz(data []byte) int {
	dest, err := os.MkdirTemp("", "mayhem-zip-")
	if err != nil {
		panic(err)
	}
	defer os.RemoveAll(dest)
	if _, err := ExtractZip(bytes.NewReader(data), int64(len(data)), dest); err != nil {
		return 0
	}
	if root, err := FindLedgerRoot(dest); err == nil {
		ReadAccountFiles(root)
	}
	ListFiles(dest)
	return 0
}
