package account

import (
	"context"
	"crypto/rand"
	"encoding/base64"
	"errors"
	"fmt"
	"unicode/utf8"

	"golang.org/x/crypto/argon2"
)

const (
	MinPasswordLength = 15
	MaxPasswordLength = 128
	passwordMemory    = 19 * 1024
	passwordTime      = 2
	passwordThreads   = 1
)

// Bound Argon2's aggregate memory use under concurrent sign-up requests.
var passwordHashSlots = make(chan struct{}, 2)

var (
	ErrPasswordRequired = errors.New("password is required")
	ErrPasswordInvalid  = errors.New("password must be valid UTF-8")
	ErrPasswordTooShort = errors.New("password is too short")
	ErrPasswordTooLong  = errors.New("password is too long")
)

func ValidatePassword(password string) error {
	if password == "" {
		return ErrPasswordRequired
	}
	if !utf8.ValidString(password) {
		return ErrPasswordInvalid
	}
	length := utf8.RuneCountInString(password)
	if length < MinPasswordLength {
		return ErrPasswordTooShort
	}
	if length > MaxPasswordLength {
		return ErrPasswordTooLong
	}
	return nil
}

func hashPassword(ctx context.Context, password string) ([]byte, []byte, error) {
	if err := ctx.Err(); err != nil {
		return nil, nil, err
	}
	select {
	case passwordHashSlots <- struct{}{}:
		defer func() { <-passwordHashSlots }()
	case <-ctx.Done():
		return nil, nil, ctx.Err()
	}

	salt := make([]byte, 16)
	if _, err := rand.Read(salt); err != nil {
		return nil, nil, fmt.Errorf("generate password salt: %w", err)
	}
	hash := argon2.IDKey([]byte(password), salt, passwordTime, passwordMemory, passwordThreads, 32)
	if err := ctx.Err(); err != nil {
		return nil, nil, err
	}
	encoded := fmt.Sprintf("$argon2id$v=%d$m=%d,t=%d,p=%d$%s$%s", argon2.Version, passwordMemory, passwordTime, passwordThreads,
		base64.RawStdEncoding.EncodeToString(salt), base64.RawStdEncoding.EncodeToString(hash))
	return []byte(encoded), salt, nil
}
