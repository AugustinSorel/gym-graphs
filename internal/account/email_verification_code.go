package account

import (
	"crypto/rand"
	"errors"
	"fmt"
	"math/big"
	"strings"
)

type EmailVerificationCode string

var (
	ErrVerificationCodeRequired = errors.New("verification code is required")
	ErrVerificationCodeInvalid  = errors.New("verification code must contain six ASCII digits")
)

func ParseEmailVerificationCode(raw string) (EmailVerificationCode, error) {
	code := strings.TrimSpace(raw)
	if code == "" {
		return "", ErrVerificationCodeRequired
	}
	if len(code) != 6 {
		return "", ErrVerificationCodeInvalid
	}
	for i := range code {
		if code[i] < '0' || code[i] > '9' {
			return "", ErrVerificationCodeInvalid
		}
	}
	return EmailVerificationCode(code), nil
}

func NewEmailVerificationCode() (EmailVerificationCode, error) {
	code, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		return "", err
	}
	return EmailVerificationCode(fmt.Sprintf("%06d", code.Int64())), nil
}
