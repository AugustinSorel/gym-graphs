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

func (h *handler) signUpCookie(token account.SessionToken, expiresAt time.Time) *http.Cookie {
	maxAge := int(time.Until(expiresAt).Seconds())
	if maxAge <= 0 {
		maxAge = -1
	}
	return &http.Cookie{
		Name:     signUpCookieName,
		Value:    string(token),
		Path:     signUpCookiePath,
		Expires:  expiresAt,
		MaxAge:   maxAge,
		HttpOnly: true,
		Secure:   true,
		SameSite: http.SameSiteLaxMode,
	}
}

func (h *handler) authCookie(token account.SessionToken, expiresAt time.Time) *http.Cookie {
	cookie := h.signUpCookie(token, expiresAt)
	cookie.Name = authCookieName
	cookie.Path = "/"
	return cookie
}
