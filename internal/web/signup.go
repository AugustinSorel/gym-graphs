package web

import (
	"bytes"
	"context"
	"errors"
	"log/slog"
	"net/http"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/account"
	"github.com/AugustinSorel/gym-graphs/internal/web/templates"
	"github.com/a-h/templ"
)

func showSignUp(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := templates.SignUp().Render(r.Context(), w); err != nil {
		http.Error(w, "could not render sign-up page", http.StatusInternalServerError)
	}
}

func (h *handler) submitSignUp(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	renderError := templ.WithErrorHandler(func(r *http.Request, err error) http.Handler {
		slog.ErrorContext(r.Context(), "could not render sign-up form", "error", err)
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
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
	ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
	defer cancel()
	pending, err := account.BeginSignUp(ctx, h.queries, props.EmailAddress)
	if err != nil {
		status := http.StatusUnprocessableEntity
		switch {
		case errors.Is(err, account.ErrEmailRequired):
			props.EmailError = "Enter your email address."
		case errors.Is(err, account.ErrEmailInvalid):
			props.EmailError = "Enter a valid email address."
		default:
			status = http.StatusInternalServerError
			slog.ErrorContext(r.Context(), "could not begin sign-up", "error", err)
			props.FormError = "We could not process your request. Please try again."
		}
		templ.Handler(templates.SignUpForm(props), templ.WithStatus(status), renderError).ServeHTTP(w, r)
		return
	}

	slog.InfoContext(r.Context(), "checked sign-up email availability", "email_available", pending.EmailAvailable)
	slog.InfoContext(r.Context(), "created sign-up session")
	props.FormError = "Email verification is not available yet."

	var body bytes.Buffer
	if err := templates.SignUpForm(props).Render(r.Context(), &body); err != nil {
		slog.ErrorContext(r.Context(), "could not render sign-up form", "error", err)
		http.Error(w, "could not render sign-up form", http.StatusInternalServerError)
		return
	}
	http.SetCookie(w, h.signUpCookie(pending.Token, pending.ExpiresAt))
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(http.StatusNotImplemented)
	if _, err := body.WriteTo(w); err != nil {
		slog.ErrorContext(r.Context(), "could not write sign-up response", "error", err)
	}
}
