package account

import (
	"errors"
	"unicode/utf8"
)

const (
	MinPasswordLength = 15
	MaxPasswordLength = 128
)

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
