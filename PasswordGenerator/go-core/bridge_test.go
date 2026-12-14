package main

import (
	"strings"
	"testing"

	"github.com/sethvargo/go-password/password"
)

func TestGeneratePasswordBasic(t *testing.T) {
	resp := generatePassword(generateRequest{
		Length:      20,
		NumDigits:   4,
		NumSymbols:  4,
		NoUpper:     false,
		AllowRepeat: true,
	})
	if resp.Error != "" {
		t.Fatalf("unexpected error: %s", resp.Error)
	}
	if len(resp.Password) != 20 {
		t.Fatalf("expected length 20, got %d", len(resp.Password))
	}

	var digits, symbols int
	for _, r := range resp.Password {
		if strings.ContainsRune(password.Digits, r) {
			digits++
		} else if strings.ContainsRune(password.Symbols, r) {
			symbols++
		}
	}
	if digits != 4 {
		t.Fatalf("expected 4 digits, got %d in %q", digits, resp.Password)
	}
	if symbols != 4 {
		t.Fatalf("expected 4 symbols, got %d in %q", symbols, resp.Password)
	}
}

func TestGeneratePasswordNoUpperAndCustomSymbols(t *testing.T) {
	resp := generatePassword(generateRequest{
		Length:      16,
		NumDigits:   3,
		NumSymbols:  3,
		NoUpper:     true,
		AllowRepeat: false,
		Symbols:     "!@#$%",
	})
	if resp.Error != "" {
		t.Fatalf("unexpected error: %s", resp.Error)
	}
	if len(resp.Password) != 16 {
		t.Fatalf("expected length 16, got %d", len(resp.Password))
	}
	seen := make(map[rune]bool)
	for _, r := range resp.Password {
		if seen[r] {
			t.Fatalf("unexpected repeated char %q in %q", r, resp.Password)
		}
		seen[r] = true
		if strings.ContainsRune(password.UpperLetters, r) {
			t.Fatalf("unexpected uppercase char %q in %q", r, resp.Password)
		}
		if strings.ContainsRune(password.Symbols, r) && !strings.ContainsRune("!@#$%", r) {
			t.Fatalf("unexpected symbol %q outside custom set in %q", r, resp.Password)
		}
	}
}

func TestGeneratePasswordValidationErrors(t *testing.T) {
	cases := []struct {
		name string
		req  generateRequest
	}{
		{
			name: "zero length",
			req:  generateRequest{Length: 0},
		},
		{
			name: "digits plus symbols exceed length",
			req:  generateRequest{Length: 8, NumDigits: 5, NumSymbols: 5},
		},
		{
			name: "too many digits without repeats",
			req:  generateRequest{Length: 20, NumDigits: 11, NumSymbols: 0, AllowRepeat: false},
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			resp := generatePassword(tc.req)
			if resp.Error == "" {
				t.Fatalf("expected error for %s, got password %q", tc.name, resp.Password)
			}
		})
	}
}
