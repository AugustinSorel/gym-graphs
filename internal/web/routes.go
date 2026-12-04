package web

import (
	"net/http"
)

func NewRouter() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /sign-up", showSignUp)
	mux.HandleFunc("POST /sign-up", submitSignUp)
	return mux
}
