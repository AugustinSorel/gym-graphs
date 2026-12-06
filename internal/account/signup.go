package account

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"math/big"
	"net/mail"
	"strings"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/database"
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

func BeginSignUp(ctx context.Context, queries *database.Queries, email string) (PendingSignUp, error) {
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
	code, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		return PendingSignUp{}, fmt.Errorf("generate sign-up verification code: %w", err)
	}

	session, err := queries.CreateSignUpSession(ctx, database.CreateSignUpSessionParams{
		SecretHash:                   secretHash[:],
		EmailAddress:                 email,
		EmailAddressVerificationCode: fmt.Sprintf("%06d", code.Int64()),
	})
	if err != nil {
		return PendingSignUp{}, fmt.Errorf("create sign-up session: %w", err)
	}

	return PendingSignUp{
		Token:          secret.Encode(session.ID),
		ExpiresAt:      session.CreatedAt.Time.Add(signUpSessionLifetime).UTC(),
		EmailAvailable: !exists,
	}, nil
}
