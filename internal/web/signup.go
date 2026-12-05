package web

import (
	"net/http"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/web/templates"
)

func showSignUp(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := templates.SignUp().Render(r.Context(), w); err != nil {
		http.Error(w, "could not render sign-up page", http.StatusInternalServerError)
	}
}

func submitSignUp(w http.ResponseWriter, r *http.Request) {

	time.Sleep(5 * time.Second)

	http.Error(w, "sign-up submission is not implemented yet", http.StatusNotImplemented)
}
