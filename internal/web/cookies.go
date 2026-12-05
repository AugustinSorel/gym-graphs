package web

import (
	"net/http"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/config"
)

const (
	signUpCookieName = "sign_up_session"
	signUpCookiePath = "/sign-up"
)

func (h *handler) signUpCookie(token string, expiresAt time.Time) *http.Cookie {
	maxAge := int(time.Until(expiresAt).Seconds())
	if maxAge <= 0 {
		maxAge = -1
	}
	return &http.Cookie{
		Name:     signUpCookieName,
		Value:    token,
		Path:     signUpCookiePath,
		Expires:  expiresAt,
		MaxAge:   maxAge,
		HttpOnly: true,
		Secure:   h.env == config.Production,
		SameSite: http.SameSiteLaxMode,
	}
}
