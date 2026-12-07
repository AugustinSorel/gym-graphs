package email

import (
	"errors"
	"net/mail"
	"strings"
)

// EmailAddress is a bare mailbox address, not proof of ownership or availability.
type EmailAddress string

var (
	ErrAddressRequired = errors.New("email address is required")
	ErrAddressInvalid  = errors.New("email address is invalid")
)

func ParseEmailAddress(raw string) (EmailAddress, error) {
	address := strings.TrimSpace(raw)
	if address == "" {
		return "", ErrAddressRequired
	}
	parsed, err := mail.ParseAddress(address)
	if err != nil || parsed.Address != address || strings.ContainsAny(address, "\r\n") {
		return "", ErrAddressInvalid
	}
	return EmailAddress(address), nil
}
