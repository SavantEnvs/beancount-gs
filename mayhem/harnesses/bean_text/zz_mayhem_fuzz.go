package ledger

import "encoding/json"

// Mayhem harness (copied into this package by mayhem/build.sh; not part of upstream).
// The input is a JSON transaction as a client would POST it; Validate + BuildBeanText run on it.
func Fuzz(data []byte) int {
	var t Transaction
	if err := json.Unmarshal(data, &t); err != nil {
		return -1
	}
	BuildBeanText(t, "CNY")
	return 0
}
