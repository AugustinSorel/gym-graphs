package web

import (
	"errors"
	"log/slog"
	"net/http"
	"net/mail"
	"strings"

	"github.com/AugustinSorel/gym-graphs/internal/web/templates"
	"github.com/a-h/templ"
)

func showSignUp(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := templates.SignUp().Render(r.Context(), w); err != nil {
		http.Error(w, "could not render sign-up page", http.StatusInternalServerError)
	}
}

func submitSignUp(w http.ResponseWriter, r *http.Request) {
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
	props.EmailError = validateSignUpEmail(props.EmailAddress)
	if props.EmailError != "" {
		templ.Handler(templates.SignUpForm(props), templ.WithStatus(http.StatusUnprocessableEntity), renderError).ServeHTTP(w, r)
		return
	}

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
