package web

import (
	"context"
	"log/slog"
	"net/http"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/account"
)

func (h *handler) requireSignUpState(required account.SignUpState) func(http.Handler) http.Handler {
	if required != account.SignUpEmailUnverified && required != account.SignUpEmailVerified {
		panic("signup middleware requires an unverified or verified state")
	}

	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			w.Header().Set("Cache-Control", "no-store")
			cookie, err := r.Cookie(signUpCookieName)
			if err != nil {
				redirect(w, r, "/sign-up")
				return
			}

			ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
			defer cancel()
			state, err := account.GetSignUpState(ctx, h.queries, account.SessionToken(cookie.Value))
			if err != nil {
				slog.ErrorContext(r.Context(), "could not check sign-up session", "error", err)
				http.Error(w, "could not check sign-up session", http.StatusInternalServerError)
				return
			}
			if state == required {
				next.ServeHTTP(w, r)
				return
			}

			switch state {
			case account.SignUpEmailUnverified:
				redirect(w, r, "/sign-up/verify-email-address")
			case account.SignUpEmailVerified:
				redirect(w, r, "/sign-up/set-password")
			default:
				redirect(w, r, "/sign-up")
			}
		})
	}
}
