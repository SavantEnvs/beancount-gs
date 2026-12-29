package script

import "strconv"

// Mayhem harness (copied into legacy/script by mayhem/build.sh; not part of upstream).
// Ported from the legacy mayhemheroes integration (fuzzScript.go): first digit selects the function.
func Fuzz(data []byte) int {
	num := 0
	if len(data) >= 1 {
		num, _ = strconv.Atoi(string(data[0]))
	}
	content := string(data)
	switch num {
	case 1:
		LoadLedgerAccounts(content)
	default:
		GetAccountIconName(content)
	}
	return 0
}
