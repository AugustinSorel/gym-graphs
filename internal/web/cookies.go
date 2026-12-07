package web

import (
	"net/http"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/account"
)

const (
	authCookieName   = "auth_session"
	signUpCookieName = "sign_up_session"
	signUpCookiePath = "/sign-up"
)

func (h *handler) signUpCookie(token account.SignUpToken, expiresAt time.Time) *http.Cookie {
	return sessionCookie(signUpCookieName, signUpCookiePath, string(token), expiresAt)
}

func (h *handler) authCookie(token account.AuthToken, expiresAt time.Time) *http.Cookie {
	return sessionCookie(authCookieName, "/", string(token), expiresAt)
}

func sessionCookie(name, path, token string, expiresAt time.Time) *http.Cookie {
	maxAge := int(time.Until(expiresAt).Seconds())
	if maxAge <= 0 {
		maxAge = -1
	}
	return &http.Cookie{
		Name:     name,
		Value:    token,
		Path:     path,
		Expires:  expiresAt,
		MaxAge:   maxAge,
		HttpOnly: true,
		Secure:   true,
		SameSite: http.SameSiteLaxMode,
	}
}
