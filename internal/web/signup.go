package web

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"errors"
	"fmt"
	"log/slog"
	"math/big"
	"net/http"
	"net/mail"
	"strings"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/config"
	"github.com/AugustinSorel/gym-graphs/internal/database"
	"github.com/AugustinSorel/gym-graphs/internal/web/templates"
	"github.com/a-h/templ"
)

func showSignUp(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := templates.SignUp().Render(r.Context(), w); err != nil {
		http.Error(w, "could not render sign-up page", http.StatusInternalServerError)
	}
}

func submitSignUp(w http.ResponseWriter, r *http.Request, queries *database.Queries, env config.Environment) {
	w.Header().Set("Cache-Control", "no-store")
	renderError := templ.WithErrorHandler(func(r *http.Request, err error) http.Handler {
		slog.ErrorContext(r.Context(), "could not render sign-up form", "error", err)
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			w.Header().Del("Set-Cookie")
			http.Error(w, "could not render sign-up form", http.StatusInternalServerError)
		})
	})

	r.Body = http.MaxBytesReader(w, r.Body, 8<<10)
	if err := r.ParseForm(); err != nil {
		status := http.StatusBadRequest
		props := templates.SignUpFormProps{FormError: "The form could not be read. Please try again."}

		if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
			status = http.StatusRequestEntityTooLarge
			props.FormError = "The form is too large. Enter only your email address."
		}
		templ.Handler(templates.SignUpForm(props), templ.WithStatus(status), renderError).ServeHTTP(w, r)
		return
	}

	props := templates.SignUpFormProps{EmailAddress: r.PostForm.Get("email_address")}
	props.EmailError = validateSignUpEmail(props.EmailAddress)
	if props.EmailError != "" {
		templ.Handler(templates.SignUpForm(props), templ.WithStatus(http.StatusUnprocessableEntity), renderError).ServeHTTP(w, r)
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
	defer cancel()
	exists, err := queries.EmailExists(ctx, strings.TrimSpace(props.EmailAddress))
	if err != nil {
		slog.ErrorContext(r.Context(), "could not check sign-up email availability", "error", err)
		props.FormError = "We could not process your request. Please try again."
		templ.Handler(templates.SignUpForm(props), templ.WithStatus(http.StatusInternalServerError), renderError).ServeHTTP(w, r)
		return
	}

	slog.InfoContext(r.Context(), "checked sign-up email availability", "email_available", !exists)

	secret := make([]byte, 32)
	rand.Read(secret)
	secretHash := sha256.Sum256(secret)
	code, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		slog.ErrorContext(r.Context(), "could not generate sign-up verification code", "error", err)
		props.FormError = "We could not process your request. Please try again."
		templ.Handler(templates.SignUpForm(props), templ.WithStatus(http.StatusInternalServerError), renderError).ServeHTTP(w, r)
		return
	}

	session, err := queries.CreateSignUpSession(ctx, database.CreateSignUpSessionParams{
		SecretHash:                   secretHash[:],
		EmailAddress:                 strings.TrimSpace(props.EmailAddress),
		EmailAddressVerificationCode: fmt.Sprintf("%06d", code.Int64()),
	})
	if err != nil {
		slog.ErrorContext(r.Context(), "could not create sign-up session", "error", err)
		props.FormError = "We could not process your request. Please try again."
		templ.Handler(templates.SignUpForm(props), templ.WithStatus(http.StatusInternalServerError), renderError).ServeHTTP(w, r)
		return
	}

	const sessionLifetime = 24 * time.Hour
	expiresAt := session.CreatedAt.Time.Add(sessionLifetime)
	encodedSecret := base64.StdEncoding.EncodeToString(secret)
	token := fmt.Sprintf("%d.%s", session.ID, encodedSecret)
	http.SetCookie(w, &http.Cookie{
		Name:     "sign_up_session",
		Value:    token,
		Path:     "/sign-up",
		Expires:  expiresAt,
		MaxAge:   int(sessionLifetime.Seconds()),
		HttpOnly: true,
		Secure:   env == config.Production,
		SameSite: http.SameSiteLaxMode,
	})
	slog.InfoContext(r.Context(), "created sign-up session")
	props.FormError = "Email verification is not available yet."
	templ.Handler(templates.SignUpForm(props), templ.WithStatus(http.StatusNotImplemented), renderError).ServeHTTP(w, r)
}

func validateSignUpEmail(email string) string {
	email = strings.TrimSpace(email)
	if email == "" {
		return "Enter your email address."
	}
	address, err := mail.ParseAddress(email)
	if err != nil || address.Address != email {
		return "Enter a valid email address."
	}
	return ""
}
