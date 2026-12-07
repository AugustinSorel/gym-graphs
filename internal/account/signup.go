package account

import (
	"context"
	"crypto/subtle"
	"errors"
	"fmt"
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
	Token          SignUpToken
	ExpiresAt      time.Time
	EmailAvailable bool
}

type CompletedSignUp struct {
	Token     AuthToken
	ExpiresAt time.Time
}

type SignUpState uint8

const (
	SignUpInvalid SignUpState = iota
	SignUpEmailUnverified
	SignUpEmailVerified
)

func GetSignUpState(ctx context.Context, queries *database.Queries, token SignUpToken) (SignUpState, error) {
	id, secret, err := token.parse()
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

func GetVerifiedSignUpEmail(ctx context.Context, queries *database.Queries, token SignUpToken) (mailer.EmailAddress, error) {
	id, secret, err := token.parse()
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
	address, err := mailer.ParseEmailAddress(string(session.EmailAddress))
	if err != nil {
		return "", fmt.Errorf("parse verified sign-up email: %w", err)
	}
	return address, nil
}

func CompleteSignUp(ctx context.Context, db database.TransactionBeginner, token SignUpToken, password string) (CompletedSignUp, error) {
	id, secret, err := token.parse()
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
	session, err := database.CompleteSignUpTransaction(ctx, db, database.CompleteSignUpParams{
		ID:              id,
		SecretHash:      secretHash[:],
		LifetimeSeconds: signUpSessionLifetime.Seconds(),
		PasswordHash:    passwordHash,
		PasswordSalt:    salt,
		AuthSecretHash:  authSecretHash[:],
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
		Token:     newAuthToken(session.ID, authSecret),
		ExpiresAt: session.CreatedAt.Time.Add(authSessionLifetime).UTC(),
	}, nil
}

func VerifySignUpEmail(ctx context.Context, queries *database.Queries, token SignUpToken, rawCode string) error {
	code, err := ParseEmailVerificationCode(rawCode)
	if err != nil {
		return err
	}

	id, secret, err := token.parse()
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

func CancelSignUp(ctx context.Context, queries *database.Queries, token SignUpToken) error {
	id, secret, err := token.parse()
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
	Send(ctx context.Context, to mailer.EmailAddress, message mailer.Message) error
}

func ResendSignUpCode(ctx context.Context, queries *database.Queries, sender EmailSender, token SignUpToken) error {
	id, secret, err := token.parse()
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

	address, err := mailer.ParseEmailAddress(string(session.EmailAddress))
	if err != nil {
		return fmt.Errorf("parse sign-up email for resend: %w", err)
	}
	exists, err := queries.EmailExists(ctx, string(address))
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
	if err := sender.Send(ctx, address, message); err != nil {
		return fmt.Errorf("resend sign-up verification email: %w", err)
	}
	return nil
}

func BeginSignUp(ctx context.Context, queries *database.Queries, sender EmailSender, rawEmail string) (PendingSignUp, error) {
	address, err := mailer.ParseEmailAddress(rawEmail)
	if errors.Is(err, mailer.ErrAddressRequired) {
		return PendingSignUp{}, ErrEmailRequired
	}
	if err != nil {
		return PendingSignUp{}, ErrEmailInvalid
	}

	exists, err := queries.EmailExists(ctx, string(address))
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
		EmailAddress:                 address,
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
		if err := sender.Send(ctx, address, message); err != nil {
			return PendingSignUp{}, fmt.Errorf("send sign-up verification email: %w", err)
		}
	}

	return PendingSignUp{
		Token:          newSignUpToken(session.ID, secret),
		ExpiresAt:      session.CreatedAt.Time.Add(signUpSessionLifetime).UTC(),
		EmailAvailable: !exists,
	}, nil
}
