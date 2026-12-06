package account

import (
	"crypto/rand"
	"fmt"
	"math/big"
)

type EmailVerificationCode string

func NewEmailVerificationCode() (EmailVerificationCode, error) {
	code, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		return "", err
	}
	return EmailVerificationCode(fmt.Sprintf("%06d", code.Int64())), nil
}
