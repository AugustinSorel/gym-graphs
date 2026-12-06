package web

import (
	"context"
	"log/slog"
	"net/http"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/account"
)

func (h *handler) requireGuest(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		cookie, err := r.Cookie(authCookieName)
		if err != nil {
			next.ServeHTTP(w, r)
			return
		}

		ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
		defer cancel()

		signedIn, err := account.IsSignedIn(ctx, h.queries, account.SessionToken(cookie.Value))
		if err != nil {
			slog.ErrorContext(r.Context(), "could not check authentication session", "error", err)
			http.Error(w, "could not check authentication session", http.StatusInternalServerError)
			return
		}

		if !signedIn {
			next.ServeHTTP(w, r)
			return
		}

		if r.Header.Get("HX-Request") == "true" {
			w.Header().Set("HX-Redirect", "/exercises")
			w.WriteHeader(http.StatusOK)
			return
		}

		http.Redirect(w, r, "/exercises", http.StatusSeeOther)
	})
}
