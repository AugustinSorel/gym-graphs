package account

import (
	"context"
	"errors"
	"fmt"
	"net/mail"
	"strings"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/database"
	mailer "github.com/AugustinSorel/gym-graphs/internal/email"
)

var (
	ErrEmailRequired = errors.New("email address is required")
	ErrEmailInvalid  = errors.New("email address is invalid")
)

const signUpSessionLifetime = 24 * time.Hour

type PendingSignUp struct {
	Token          SessionToken
	ExpiresAt      time.Time
	EmailAvailable bool
}

type EmailSender interface {
	Send(ctx context.Context, to string, message mailer.Message) error
}

func BeginSignUp(ctx context.Context, queries *database.Queries, sender EmailSender, email string) (PendingSignUp, error) {
	email = strings.TrimSpace(email)
	if email == "" {
		return PendingSignUp{}, ErrEmailRequired
	}

	address, err := mail.ParseAddress(email)
	if err != nil || address.Address != email {
		return PendingSignUp{}, ErrEmailInvalid
	}

	exists, err := queries.EmailExists(ctx, email)
	if err != nil {
		return PendingSignUp{}, fmt.Errorf("check email availability: %w", err)
	}

	secret := NewSessionSecret()
	secretHash := secret.Hash()
	verificationCode, err := NewEmailVerificationCode()
	if err != nil {
		return PendingSignUp{}, fmt.Errorf("generate sign-up verification code: %w", err)
	}

	session, err := queries.CreateSignUpSession(ctx, database.CreateSignUpSessionParams{
		SecretHash:                   secretHash[:],
		EmailAddress:                 email,
		EmailAddressVerificationCode: string(verificationCode),
	})
	if err != nil {
		return PendingSignUp{}, fmt.Errorf("create sign-up session: %w", err)
	}
	if !exists {
		message, err := mailer.SignUpCode(string(verificationCode))
		if err != nil {
			return PendingSignUp{}, err
		}
		if err := sender.Send(ctx, email, message); err != nil {
			return PendingSignUp{}, fmt.Errorf("send sign-up verification email: %w", err)
		}
	}

	return PendingSignUp{
		Token:          secret.Encode(session.ID),
		ExpiresAt:      session.CreatedAt.Time.Add(signUpSessionLifetime).UTC(),
		EmailAvailable: !exists,
	}, nil
}
