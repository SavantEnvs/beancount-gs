package ledger

import "bytes"

// Mayhem harness (copied into this package by mayhem/build.sh; not part of upstream).
// First byte picks the bank statement parser, the rest is the CSV file.
func Fuzz(data []byte) int {
	if len(data) < 1 {
		return -1
	}
	sources := []string{"alipay", "wechat", "icbc", "abc"}
	rows, err := parseImportCSV(sources[int(data[0])%len(sources)], bytes.NewReader(data[1:]))
	if err != nil {
		return 0
	}
	for _, r := range rows {
		suggestImportAccount(r.Number)
	}
	return 0
}
