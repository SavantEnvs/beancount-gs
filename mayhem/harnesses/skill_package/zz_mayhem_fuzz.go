package agent

// Mayhem harness (copied into this package by mayhem/build.sh; not part of upstream).
// The input is an uploaded skill package (ZIP with a SKILL.md).
func Fuzz(data []byte) int {
	_, _, err := ReadPackage(data)
	if err != nil {
		return 0
	}
	return 0
}
