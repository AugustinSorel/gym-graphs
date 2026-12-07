package account

import (
	"context"
	"errors"
	"fmt"
	"time"
	"unicode/utf8"

	"github.com/AugustinSorel/gym-graphs/internal/database"
	"github.com/AugustinSorel/gym-graphs/internal/email"
	"github.com/jackc/pgx/v5"
)

var ErrCredentialsInvalid = errors.New("invalid email address or password")

type SignedIn struct {
	Token     AuthToken
	ExpiresAt time.Time
}

// A missing account must incur the same Argon2 work as an incorrect password.
const dummyPasswordHash = "$argon2id$v=19$m=19456,t=2,p=1$AAAAAAAAAAAAAAAAAAAAAA$AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"

func SignIn(ctx context.Context, queries *database.Queries, rawEmail, password string) (SignedIn, error) {
	address, err := email.ParseEmailAddress(rawEmail)
	if errors.Is(err, email.ErrAddressRequired) {
		return SignedIn{}, ErrEmailRequired
	}
	if err != nil {
		return SignedIn{}, ErrEmailInvalid
	}
	if password == "" {
		return SignedIn{}, ErrPasswordRequired
	}
	if !utf8.ValidString(password) {
		return SignedIn{}, ErrPasswordInvalid
	}
	if utf8.RuneCountInString(password) > MaxPasswordLength {
		return SignedIn{}, ErrPasswordTooLong
	}

	credentials, err := queries.GetSignInCredentials(ctx, string(address))
	missing := errors.Is(err, pgx.ErrNoRows)
	if err != nil && !missing {
		return SignedIn{}, fmt.Errorf("get sign-in credentials: %w", err)
	}
	encoded := credentials.PasswordHash
	if missing {
		encoded = []byte(dummyPasswordHash)
	}
	valid, err := verifyPassword(ctx, password, encoded)
	if err != nil {
		return SignedIn{}, fmt.Errorf("verify sign-in password: %w", err)
	}
	if missing || !valid {
		return SignedIn{}, ErrCredentialsInvalid
	}

	secret := NewSessionSecret()
	secretHash := secret.Hash()
	// Recheck the password hash so an intervening password change cannot authenticate stale credentials.
	session, err := queries.CreateSignInSession(ctx, database.CreateSignInSessionParams{
		UserID:       credentials.ID,
		SecretHash:   secretHash[:],
		PasswordHash: credentials.PasswordHash,
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return SignedIn{}, ErrCredentialsInvalid
	}
	if err != nil {
		return SignedIn{}, fmt.Errorf("create sign-in session: %w", err)
	}
	return SignedIn{
		Token:     newAuthToken(session.ID, secret),
		ExpiresAt: session.CreatedAt.Time.Add(authSessionLifetime).UTC(),
	}, nil
}
