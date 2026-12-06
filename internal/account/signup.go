package account

import (
	"context"
	"crypto/subtle"
	"errors"
	"fmt"
	"net/mail"
	"strings"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/database"
	mailer "github.com/AugustinSorel/gym-graphs/internal/email"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
)

var (
	ErrEmailRequired             = errors.New("email address is required")
	ErrEmailInvalid              = errors.New("email address is invalid")
	ErrEmailUnavailable          = errors.New("email address is no longer available")
	ErrSignUpSessionInvalid      = errors.New("sign-up session is invalid or expired")
	ErrSignUpAlreadyVerified     = errors.New("sign-up email is already verified")
	ErrVerificationCodeIncorrect = errors.New("verification code is incorrect")
	ErrSignUpSessionChanged      = errors.New("sign-up session changed during operation")
)

const signUpSessionLifetime = 24 * time.Hour

type PendingSignUp struct {
	Token          SessionToken
	ExpiresAt      time.Time
	EmailAvailable bool
}

type CompletedSignUp struct {
	Token     SessionToken
	ExpiresAt time.Time
}

type SignUpState uint8

const (
	SignUpInvalid SignUpState = iota
	SignUpEmailUnverified
	SignUpEmailVerified
)

func GetSignUpState(ctx context.Context, queries *database.Queries, token SessionToken) (SignUpState, error) {
	id, secret, err := ParseSessionToken(string(token))
	if err != nil {
		return SignUpInvalid, nil
	}

	session, err := queries.GetSignUpSession(ctx, id)
	if errors.Is(err, pgx.ErrNoRows) {
		return SignUpInvalid, nil
	}
	if err != nil {
		return SignUpInvalid, fmt.Errorf("get sign-up session: %w", err)
	}

	if !sessionCredentialsValid(secret, session.SecretHash, session.CreatedAt, signUpSessionLifetime) {
		return SignUpInvalid, nil
	}

	if session.EmailAddressVerifiedAt.Valid {
		return SignUpEmailVerified, nil
	}
	return SignUpEmailUnverified, nil
}

func GetVerifiedSignUpEmail(ctx context.Context, queries *database.Queries, token SessionToken) (string, error) {
	id, secret, err := ParseSessionToken(string(token))
	if err != nil {
		return "", ErrSignUpSessionInvalid
	}

	session, err := queries.GetSignUpSessionForSetPassword(ctx, id)
	if errors.Is(err, pgx.ErrNoRows) {
		return "", ErrSignUpSessionInvalid
	}
	if err != nil {
		return "", fmt.Errorf("get sign-up session for setting password: %w", err)
	}
	if !sessionCredentialsValid(secret, session.SecretHash, session.CreatedAt, signUpSessionLifetime) || !session.EmailAddressVerifiedAt.Valid {
		return "", ErrSignUpSessionInvalid
	}
	return session.EmailAddress, nil
}

func CompleteSignUp(ctx context.Context, queries *database.Queries, token SessionToken, password string) (CompletedSignUp, error) {
	id, secret, err := ParseSessionToken(string(token))
	if err != nil {
		return CompletedSignUp{}, ErrSignUpSessionInvalid
	}
	if err := ValidatePassword(password); err != nil {
		return CompletedSignUp{}, err
	}
	passwordHash, salt, err := hashPassword(ctx, password)
	if err != nil {
		return CompletedSignUp{}, fmt.Errorf("hash sign-up password: %w", err)
	}
	secretHash := secret.Hash()
	authSecret := NewSessionSecret()
	authSecretHash := authSecret.Hash()
	var session database.CompleteSignUpRow
	err = queries.InTransaction(ctx, func(tx *database.Queries) error {
		var err error
		session, err = tx.CompleteSignUp(ctx, database.CompleteSignUpParams{
			ID:              id,
			SecretHash:      secretHash[:],
			LifetimeSeconds: signUpSessionLifetime.Seconds(),
			PasswordHash:    passwordHash,
			PasswordSalt:    salt,
			AuthSecretHash:  authSecretHash[:],
		})
		return err
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return CompletedSignUp{}, ErrSignUpSessionInvalid
	}
	if pgErr, ok := errors.AsType[*pgconn.PgError](err); ok && pgErr.Code == "23505" &&
		(pgErr.ConstraintName == "users_email_address_key" || pgErr.ConstraintName == "users_email_address_lower_key") {
		return CompletedSignUp{}, ErrEmailUnavailable
	}
	if err != nil {
		return CompletedSignUp{}, fmt.Errorf("complete sign-up: %w", err)
	}
	return CompletedSignUp{
		Token:     authSecret.Encode(session.ID),
		ExpiresAt: session.CreatedAt.Time.Add(authSessionLifetime).UTC(),
	}, nil
}

func VerifySignUpEmail(ctx context.Context, queries *database.Queries, token SessionToken, rawCode string) error {
	code, err := ParseEmailVerificationCode(rawCode)
	if err != nil {
		return err
	}

	id, secret, err := ParseSessionToken(string(token))
	if err != nil {
		return ErrSignUpSessionInvalid
	}

	session, err := queries.GetSignUpSessionForVerification(ctx, id)
	if errors.Is(err, pgx.ErrNoRows) {
		return ErrSignUpSessionInvalid
	}
	if err != nil {
		return fmt.Errorf("get sign-up session for verification: %w", err)
	}

	if !sessionCredentialsValid(secret, session.SecretHash, session.CreatedAt, signUpSessionLifetime) {
		return ErrSignUpSessionInvalid
	}

	if session.EmailAddressVerifiedAt.Valid {
		return ErrSignUpAlreadyVerified
	}

	if subtle.ConstantTimeCompare([]byte(code), []byte(session.EmailAddressVerificationCode)) != 1 {
		return ErrVerificationCodeIncorrect
	}

	updated, err := queries.VerifySignUpSessionEmail(ctx, database.VerifySignUpSessionEmailParams{
		ID:                           id,
		SecretHash:                   session.SecretHash,
		EmailAddressVerificationCode: string(code),
		LifetimeSeconds:              signUpSessionLifetime.Seconds(),
	})
	if err != nil || updated != 1 {
		return fmt.Errorf("verify sign-up session email: %w", err)
	}

	return nil
}

func CancelSignUp(ctx context.Context, queries *database.Queries, token SessionToken) error {
	id, secret, err := ParseSessionToken(string(token))
	if err != nil {
		return nil
	}

	session, err := queries.GetSignUpSession(ctx, id)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil
	}
	if err != nil {
		return fmt.Errorf("get sign-up session for cancellation: %w", err)
	}

	if !sessionCredentialsValid(secret, session.SecretHash, session.CreatedAt, signUpSessionLifetime) {
		return nil
	}

	deleted, err := queries.CancelSignUpSession(ctx, database.CancelSignUpSessionParams{
		ID:              id,
		SecretHash:      session.SecretHash,
		LifetimeSeconds: signUpSessionLifetime.Seconds(),
	})

	if err != nil {
		return fmt.Errorf("cancel sign-up session: %w", err)
	}
	if deleted != 1 {
		return ErrSignUpSessionChanged
	}

	return nil
}

type EmailSender interface {
	Send(ctx context.Context, to string, message mailer.Message) error
}

func ResendSignUpCode(ctx context.Context, queries *database.Queries, sender EmailSender, token SessionToken) error {
	id, secret, err := ParseSessionToken(string(token))
	if err != nil {
		return ErrSignUpSessionInvalid
	}
	session, err := queries.GetSignUpSessionForResend(ctx, id)
	if errors.Is(err, pgx.ErrNoRows) {
		return ErrSignUpSessionInvalid
	}
	if err != nil {
		return fmt.Errorf("get sign-up session for resend: %w", err)
	}
	if !sessionCredentialsValid(secret, session.SecretHash, session.CreatedAt, signUpSessionLifetime) {
		return ErrSignUpSessionInvalid
	}
	if session.EmailAddressVerifiedAt.Valid {
		return ErrSignUpAlreadyVerified
	}

	exists, err := queries.EmailExists(ctx, session.EmailAddress)
	if err != nil {
		return fmt.Errorf("check email availability for resend: %w", err)
	}
	if exists {
		return nil
	}
	message, err := mailer.SignUpCode(session.EmailAddressVerificationCode)
	if err != nil {
		return err
	}
	if err := sender.Send(ctx, session.EmailAddress, message); err != nil {
		return fmt.Errorf("resend sign-up verification email: %w", err)
	}
	return nil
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
