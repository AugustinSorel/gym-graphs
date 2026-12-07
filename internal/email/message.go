package email

import (
	"bytes"
	_ "embed"
	"fmt"
	"html/template"
)

type Message struct {
	Subject string
	Text    string
	HTML    string
}

//go:embed sign_up_code.html
var signUpCodeHTML string

var signUpCodeTemplate = template.Must(template.New("sign_up_code").Parse(signUpCodeHTML))

func SignUpCode(code string) (Message, error) {
	var html bytes.Buffer
	if err := signUpCodeTemplate.Execute(&html, code); err != nil {
		return Message{}, fmt.Errorf("render sign-up code email: %w", err)
	}
	return Message{
		Subject: "Your verification code - " + code,
		Text:    fmt.Sprintf("Your Verification Code\n\n%s\n\nThis code expires 24 hours after your signup request.\n\nIf you did not request this code, you can safely ignore this email.\nThis is an automated message. Please do not reply.\n", code),
		HTML:    html.String(),
	}, nil
}
