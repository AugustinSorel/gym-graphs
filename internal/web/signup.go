package web

import "net/http"

func showSignUp(w http.ResponseWriter, r *http.Request) {
	http.Error(w, "sign-up page is not implemented yet", http.StatusNotImplemented)
}

func submitSignUp(w http.ResponseWriter, r *http.Request) {
	http.Error(w, "sign-up submission is not implemented yet", http.StatusNotImplemented)
}
