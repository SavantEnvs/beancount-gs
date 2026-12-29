package ledger

// Mayhem harness (copied into this package by mayhem/build.sh; not part of upstream).
// First byte selects which text parser runs on the rest: bean-query position strings,
// events-file lines, or account-name validation.
func Fuzz(data []byte) int {
	if len(data) < 1 {
		return -1
	}
	s := string(data[1:])
	switch data[0] % 3 {
	case 0:
		parsePositions(s)
	case 1:
		parseEventLine(s)
	default:
		validateAccountName(s)
	}
	return 0
}
