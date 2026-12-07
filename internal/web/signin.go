package web

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/account"
	"github.com/AugustinSorel/gym-graphs/internal/web/templates"
	"github.com/a-h/templ"
)

func showSignIn(w http.ResponseWriter, r *http.Request) {
	renderSignIn(w, r, templates.SignInFormProps{}, http.StatusOK)
}

func renderSignIn(w http.ResponseWriter, r *http.Request, props templates.SignInFormProps, status int) {
	w.Header().Set("Cache-Control", "no-store")
	component := templates.SignIn(props)
	if r.Header.Get("HX-Request") == "true" && r.Method == http.MethodPost {
		component = templates.SignInForm(props)
	}
	renderError := templ.WithErrorHandler(func(r *http.Request, err error) http.Handler {
		slog.ErrorContext(r.Context(), "could not render sign-in form", "error", err)
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			http.Error(w, "could not render sign-in form", http.StatusInternalServerError)
		})
	})
	templ.Handler(component, templ.WithStatus(status), renderError).ServeHTTP(w, r)
}

func (h *handler) submitSignIn(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	props := templates.SignInFormProps{}
	r.Body = http.MaxBytesReader(w, r.Body, 8<<10)
	if err := r.ParseForm(); err != nil {
		status := http.StatusBadRequest
		props.FormError = "The form could not be read. Please try again."
		if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
			status = http.StatusRequestEntityTooLarge
			props.FormError = "The form is too large. Enter only your email address and password."
		}
		renderSignIn(w, r, props, status)
		return
	}
	props.EmailAddress = r.PostForm.Get("email_address")
	ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
	defer cancel()
	signedIn, err := account.SignIn(ctx, h.queries, props.EmailAddress, r.PostForm.Get("password"))
	status := http.StatusUnprocessableEntity
	switch {
	case errors.Is(err, account.ErrEmailRequired):
		props.EmailError = "Enter your email address."
	case errors.Is(err, account.ErrEmailInvalid):
		props.EmailError = "Enter a valid email address."
	case errors.Is(err, account.ErrPasswordRequired):
		props.PasswordError = "Enter your password."
	case errors.Is(err, account.ErrPasswordInvalid):
		props.PasswordError = "Enter a password containing valid Unicode characters."
	case errors.Is(err, account.ErrPasswordTooLong):
		props.PasswordError = fmt.Sprintf("Use no more than %d characters.", account.MaxPasswordLength)
	case errors.Is(err, account.ErrCredentialsInvalid):
		props.FormError = "The email address or password is incorrect."
	case err == nil:
		http.SetCookie(w, h.authCookie(signedIn.Token, signedIn.ExpiresAt))
		http.SetCookie(w, h.signUpCookie("", time.Unix(1, 0)))
		redirect(w, r, "/exercises")
		return
	default:
		status = http.StatusInternalServerError
		slog.ErrorContext(r.Context(), "could not sign in", "error", err)
		props.FormError = "We could not sign you in. Please try again."
	}
	renderSignIn(w, r, props, status)
}
