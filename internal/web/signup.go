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

func showSignUp(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := templates.SignUp().Render(r.Context(), w); err != nil {
		http.Error(w, "could not render sign-up page", http.StatusInternalServerError)
	}
}

func showVerifyEmailAddress(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := templates.VerifyEmailAddress().Render(r.Context(), w); err != nil {
		http.Error(w, "could not render email verification page", http.StatusInternalServerError)
	}
}

func (h *handler) showSetPassword(w http.ResponseWriter, r *http.Request) {
	cookie, err := r.Cookie(signUpCookieName)
	if err != nil {
		redirect(w, r, "/sign-up")
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
	defer cancel()

	email, err := account.GetVerifiedSignUpEmail(ctx, h.queries, account.SignUpToken(cookie.Value))
	if errors.Is(err, account.ErrSignUpSessionInvalid) {
		redirect(w, r, "/sign-up")
		return
	}
	if err != nil {
		slog.ErrorContext(r.Context(), "could not load set-password page", "error", err)
		http.Error(w, "could not load set-password page", http.StatusInternalServerError)
		return
	}

	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := templates.SetPassword(string(email)).Render(r.Context(), w); err != nil {
		http.Error(w, "could not render set-password page", http.StatusInternalServerError)
	}
}

func (h *handler) submitSetPassword(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	cookie, err := r.Cookie(signUpCookieName)
	if err != nil {
		redirect(w, r, "/sign-up")
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
	defer cancel()
	email, err := account.GetVerifiedSignUpEmail(ctx, h.queries, account.SignUpToken(cookie.Value))
	if errors.Is(err, account.ErrSignUpSessionInvalid) {
		redirect(w, r, "/sign-up")
		return
	}
	if err != nil {
		slog.ErrorContext(r.Context(), "could not load sign-up session for password validation", "error", err)
		http.Error(w, "could not load sign-up session", http.StatusInternalServerError)
		return
	}

	renderError := templ.WithErrorHandler(func(r *http.Request, err error) http.Handler {
		slog.ErrorContext(r.Context(), "could not render set-password form", "error", err)
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			http.Error(w, "could not render set-password form", http.StatusInternalServerError)
		})
	})
	props := templates.SetPasswordFormProps{EmailAddress: string(email)}
	status := http.StatusUnprocessableEntity
	r.Body = http.MaxBytesReader(w, r.Body, 8<<10)
	if err := r.ParseForm(); err != nil {
		status = http.StatusBadRequest
		props.FormError = "The form could not be read. Please try again."
		if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
			status = http.StatusRequestEntityTooLarge
			props.FormError = "The form is too large. Enter only your password."
		}
	} else {
		completed, err := account.CompleteSignUp(ctx, h.transactions, account.SignUpToken(cookie.Value), r.PostForm.Get("password"))
		switch {
		case errors.Is(err, account.ErrPasswordRequired):
			props.PasswordError = "Enter your password."
		case errors.Is(err, account.ErrPasswordInvalid):
			props.PasswordError = "Enter a password containing valid Unicode characters."
		case errors.Is(err, account.ErrPasswordTooShort):
			props.PasswordError = fmt.Sprintf("Use at least %d characters.", account.MinPasswordLength)
		case errors.Is(err, account.ErrPasswordTooLong):
			props.PasswordError = fmt.Sprintf("Use no more than %d characters.", account.MaxPasswordLength)
		case errors.Is(err, account.ErrSignUpSessionInvalid):
			redirect(w, r, "/sign-up")
			return
		case errors.Is(err, account.ErrEmailUnavailable):
			status = http.StatusConflict
			props.FormError = "This email address is no longer available. Sign in or start again with another email address."
		case err == nil:
			http.SetCookie(w, h.authCookie(completed.Token, completed.ExpiresAt))
			http.SetCookie(w, h.signUpCookie("", time.Unix(1, 0)))
			redirect(w, r, "/exercises")
			return
		default:
			status = http.StatusInternalServerError
			slog.ErrorContext(r.Context(), "could not complete sign-up", "error", err)
			props.FormError = "We could not create your account. Please try again."
		}
	}
	templ.Handler(templates.SetPasswordForm(props), templ.WithStatus(status), renderError).ServeHTTP(w, r)
}

func (h *handler) submitVerifyEmailAddress(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	renderError := templ.WithErrorHandler(func(r *http.Request, err error) http.Handler {
		slog.ErrorContext(r.Context(), "could not render email verification form", "error", err)
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			http.Error(w, "could not render email verification form", http.StatusInternalServerError)
		})
	})

	r.Body = http.MaxBytesReader(w, r.Body, 8<<10)
	if err := r.ParseForm(); err != nil {
		status := http.StatusBadRequest
		props := templates.VerifyEmailAddressFormProps{FormError: "The form could not be read. Please try again."}
		if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
			status = http.StatusRequestEntityTooLarge
			props.FormError = "The form is too large. Enter only your verification code."
		}
		templ.Handler(templates.VerifyEmailAddressForm(props), templ.WithStatus(status), renderError).ServeHTTP(w, r)
		return
	}

	props := templates.VerifyEmailAddressFormProps{Code: r.PostForm.Get("code")}
	cookie, err := r.Cookie(signUpCookieName)
	if err != nil {
		redirect(w, r, "/sign-up")
		return
	}
	ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
	defer cancel()
	if err := account.VerifySignUpEmail(ctx, h.queries, account.SignUpToken(cookie.Value), props.Code); err != nil {
		status := http.StatusUnprocessableEntity
		switch {
		case errors.Is(err, account.ErrVerificationCodeRequired):
			props.CodeError = "Enter your verification code."
		case errors.Is(err, account.ErrVerificationCodeInvalid):
			props.CodeError = "Enter a six-digit verification code."
		case errors.Is(err, account.ErrVerificationCodeIncorrect):
			props.CodeError = "The verification code is incorrect."
		case errors.Is(err, account.ErrSignUpSessionInvalid):
			redirect(w, r, "/sign-up")
			return
		case errors.Is(err, account.ErrSignUpAlreadyVerified):
			redirect(w, r, "/sign-up/set-password")
			return
		case errors.Is(err, account.ErrSignUpSessionChanged):
			status = http.StatusConflict
			props.FormError = "Your sign-up session changed. Please try again."
		default:
			status = http.StatusInternalServerError
			slog.ErrorContext(r.Context(), "could not verify sign-up email", "error", err)
			props.FormError = "We could not verify your email address. Please try again."
		}
		templ.Handler(templates.VerifyEmailAddressForm(props), templ.WithStatus(status), renderError).ServeHTTP(w, r)
		return
	}
	redirect(w, r, "/sign-up/set-password")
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
	ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
	defer cancel()
	pending, err := account.BeginSignUp(ctx, h.queries, h.sender, props.EmailAddress)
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
	http.SetCookie(w, h.signUpCookie(pending.Token, pending.ExpiresAt))

	redirect(w, r, "/sign-up/verify-email-address")
}

func (h *handler) cancelSignUp(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")

	var token account.SignUpToken
	if cookie, err := r.Cookie(signUpCookieName); err == nil {
		token = account.SignUpToken(cookie.Value)
	}

	ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
	defer cancel()

	if err := account.CancelSignUp(ctx, h.queries, token); err != nil {
		status := http.StatusInternalServerError
		props := templates.VerifyEmailAddressFormProps{FormError: "We could not cancel your sign-up. Please try again."}
		if errors.Is(err, account.ErrSignUpSessionChanged) {
			status = http.StatusConflict
			props.FormError = "Your sign-up session changed. Please try again."
		} else {
			slog.ErrorContext(r.Context(), "could not cancel sign-up", "error", err)
		}
		renderError := templ.WithErrorHandler(func(r *http.Request, err error) http.Handler {
			slog.ErrorContext(r.Context(), "could not render email verification form", "error", err)
			return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				http.Error(w, "could not render email verification form", http.StatusInternalServerError)
			})
		})
		templ.Handler(templates.VerifyEmailAddressForm(props), templ.WithStatus(status), renderError).ServeHTTP(w, r)
		return
	}

	http.SetCookie(w, h.signUpCookie("", time.Unix(1, 0)))
	redirect(w, r, "/sign-up")
}

func (h *handler) resendSignUpCode(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	cookie, err := r.Cookie(signUpCookieName)
	if err != nil {
		redirect(w, r, "/sign-up")
		return
	}
	ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
	defer cancel()
	status := http.StatusOK
	props := templates.VerifyEmailAddressFormProps{}
	if err := account.ResendSignUpCode(ctx, h.queries, h.sender, account.SignUpToken(cookie.Value)); err != nil {
		switch {
		case errors.Is(err, account.ErrSignUpSessionInvalid):
			redirect(w, r, "/sign-up")
			return
		case errors.Is(err, account.ErrSignUpAlreadyVerified):
			redirect(w, r, "/sign-up/set-password")
			return
		default:
			status = http.StatusInternalServerError
			slog.ErrorContext(r.Context(), "could not resend sign-up code", "error", err)
			props.FormError = "We could not resend your verification code. Please try again."
		}
	} else {
		props.SuccessMsg = "If this email address is available, a verification code has been sent. Check your inbox."
	}
	renderError := templ.WithErrorHandler(func(r *http.Request, err error) http.Handler {
		slog.ErrorContext(r.Context(), "could not render email verification form", "error", err)
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			http.Error(w, "could not render email verification form", http.StatusInternalServerError)
		})
	})
	templ.Handler(templates.VerifyEmailAddressForm(props), templ.WithStatus(status), renderError).ServeHTTP(w, r)
}
