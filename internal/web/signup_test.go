package web

import (
	"html"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
	"testing/fstest"
)

func TestSignUpPage(t *testing.T) {
	response := httptest.NewRecorder()
	NewRouter(fstest.MapFS{}).ServeHTTP(response, httptest.NewRequest(http.MethodGet, "/sign-up", nil))
	if response.Code != http.StatusOK {
		t.Fatalf("status = %d, want %d", response.Code, http.StatusOK)
	}
	for _, want := range []string{`<!doctype html>`, `id="sign-up-form"`, `name="email_address"`, `required`} {
		if !strings.Contains(response.Body.String(), want) {
			t.Errorf("response missing %q", want)
		}
	}
	if strings.Contains(response.Body.String(), `role="alert"`) || strings.Contains(response.Body.String(), `aria-invalid="true"`) {
		t.Error("initial form must not display errors")
	}
}

func TestSignUpSubmission(t *testing.T) {
	tests := []struct {
		name       string
		email      string
		rawBody    string
		query      string
		status     int
		message    string
		fieldError bool
	}{
		{name: "empty email", status: http.StatusUnprocessableEntity, message: "Enter your email address.", fieldError: true},
		{name: "invalid email", email: "not-an-email", status: http.StatusUnprocessableEntity, message: "Enter a valid email address.", fieldError: true},
		{name: "display name", email: "Someone <someone@example.com>", status: http.StatusUnprocessableEntity, message: "Enter a valid email address.", fieldError: true},
		{name: "multiple addresses", email: "one@example.com,two@example.com", status: http.StatusUnprocessableEntity, message: "Enter a valid email address.", fieldError: true},
		{name: "escaped input", email: `bad"><script>alert(1)</script>`, status: http.StatusUnprocessableEntity, message: "Enter a valid email address.", fieldError: true},
		{name: "query cannot supply email", query: "?email_address=query@example.com", status: http.StatusUnprocessableEntity, message: "Enter your email address.", fieldError: true},
		{name: "verification not implemented", email: "someone@example.com", status: http.StatusNotImplemented, message: "Email verification is not available yet."},
		{name: "surrounding whitespace", email: " someone@example.com ", status: http.StatusNotImplemented, message: "Email verification is not available yet."},
		{name: "malformed encoding", rawBody: "email_address=%zz", status: http.StatusBadRequest, message: "The form could not be read. Please try again."},
		{name: "oversized body", rawBody: "email_address=" + strings.Repeat("a", 8<<10), status: http.StatusRequestEntityTooLarge, message: "The form is too large. Enter only your email address."},
	}
	modes := []struct {
		name     string
		htmx     bool
		full     bool
		fragment bool
	}{
		{name: "browser"},
		{name: "htmx partial", htmx: true, fragment: true},
		{name: "htmx full", htmx: true, full: true},
	}
	router := NewRouter(fstest.MapFS{})
	for _, tc := range tests {
		for _, mode := range modes {
			t.Run(tc.name+"/"+mode.name, func(t *testing.T) {
				body := tc.rawBody
				if body == "" {
					body = url.Values{"email_address": {tc.email}}.Encode()
				}
				request := httptest.NewRequest(http.MethodPost, "/sign-up"+tc.query, strings.NewReader(body))
				request.Header.Set("Content-Type", "application/x-www-form-urlencoded")
				if mode.htmx {
					request.Header.Set("HX-Request", "true")
					requestType := "partial"
					if mode.full {
						requestType = "full"
					}
					request.Header.Set("HX-Request-Type", requestType)
				}
				response := httptest.NewRecorder()
				router.ServeHTTP(response, request)
				if response.Code != tc.status {
					t.Fatalf("status = %d, want %d", response.Code, tc.status)
				}
				if got := response.Header().Get("Content-Type"); got != "text/html; charset=utf-8" {
					t.Errorf("Content-Type = %q, want text/html; charset=utf-8", got)
				}
				if got := response.Header().Get("Cache-Control"); got != "no-store" {
					t.Errorf("Cache-Control = %q, want no-store", got)
				}
				markup := response.Body.String()
				for _, want := range []string{`id="sign-up-form"`, `hx-post="/sign-up"`, tc.message, `role="alert"`} {
					if !strings.Contains(markup, want) {
						t.Errorf("response missing %q", want)
					}
				}
				if tc.email != "" && !strings.Contains(markup, `value="`+html.EscapeString(tc.email)+`"`) {
					t.Error("response must preserve the safely escaped email value")
				}
				if strings.Contains(markup, "<!doctype html>") == mode.fragment {
					t.Errorf("full document presence is incorrect for %s", mode.name)
				}
				if strings.Contains(markup, `aria-invalid="true"`) != tc.fieldError {
					t.Error("aria-invalid must reflect the field error")
				}
				if tc.fieldError && !strings.Contains(markup, `aria-describedby="email-help email-error"`) {
					t.Error("input must reference its field error")
				}
				if strings.Contains(markup, "<script>alert(1)</script>") {
					t.Error("submitted input must not become executable markup")
				}
			})
		}
	}
}
