package email

import (
	"bytes"
	"context"
	"fmt"
	"mime"
	"mime/multipart"
	"mime/quotedprintable"
	"net"
	"net/mail"
	"net/smtp"
	"net/textproto"
	"strconv"
	"strings"
	"time"
)

// SMTP sends through a local development relay such as Mailpit, without authentication.
type SMTP struct {
	Host string
	Port int
	From string
}

func (s *SMTP) Send(ctx context.Context, to string, content Message) (err error) {
	for _, address := range []string{s.From, to} {
		parsed, parseErr := mail.ParseAddress(address)
		if parseErr != nil || parsed.Address != address || strings.ContainsAny(address, "\r\n") {
			return fmt.Errorf("SMTP: invalid mailbox")
		}
	}
	if strings.ContainsAny(content.Subject, "\r\n") {
		return fmt.Errorf("SMTP: invalid subject")
	}

	ctx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	defer func() {
		if err == nil {
			return
		}
		if cause := ctx.Err(); cause != nil {
			err = fmt.Errorf("SMTP send: %w", cause)
		} else if deadline, ok := ctx.Deadline(); ok && !time.Now().Before(deadline) {
			// The socket deadline can fire before the context timer is scheduled.
			err = fmt.Errorf("SMTP send: %w", context.DeadlineExceeded)
		}
	}()
	conn, err := (&net.Dialer{}).DialContext(ctx, "tcp", net.JoinHostPort(s.Host, strconv.Itoa(s.Port)))
	if err != nil {
		return fmt.Errorf("dial SMTP: %w", err)
	}
	defer func() { _ = conn.Close() }()
	stop := context.AfterFunc(ctx, func() { _ = conn.Close() })
	defer stop()
	deadline, _ := ctx.Deadline()
	if err := conn.SetDeadline(deadline); err != nil {
		return fmt.Errorf("set SMTP deadline: %w", err)
	}
	client, err := smtp.NewClient(conn, s.Host)
	if err != nil {
		return fmt.Errorf("connect SMTP: %w", err)
	}
	defer func() { _ = client.Close() }()
	if err := client.Mail(s.From); err != nil {
		return fmt.Errorf("SMTP MAIL: %w", err)
	}
	if err := client.Rcpt(to); err != nil {
		return fmt.Errorf("SMTP RCPT: %w", err)
	}

	var message bytes.Buffer
	alternatives := multipart.NewWriter(&message)
	fmt.Fprintf(&message, "From: %s\r\nTo: %s\r\nDate: %s\r\nSubject: %s\r\nMIME-Version: 1.0\r\nContent-Type: multipart/alternative; boundary=%q\r\n\r\n",
		s.From, to, time.Now().UTC().Format(time.RFC1123Z), mime.QEncoding.Encode("UTF-8", content.Subject), alternatives.Boundary())
	for _, part := range []struct{ contentType, body string }{
		{"text/plain", content.Text},
		{"text/html", content.HTML},
	} {
		writer, err := alternatives.CreatePart(textproto.MIMEHeader{
			"Content-Type":              {part.contentType + "; charset=UTF-8"},
			"Content-Transfer-Encoding": {"quoted-printable"},
		})
		if err != nil {
			return fmt.Errorf("create SMTP message part: %w", err)
		}
		encoded := quotedprintable.NewWriter(writer)
		if _, err := encoded.Write([]byte(part.body)); err != nil {
			return fmt.Errorf("encode SMTP message part: %w", err)
		}
		if err := encoded.Close(); err != nil {
			return fmt.Errorf("finish SMTP message part encoding: %w", err)
		}
	}
	if err := alternatives.Close(); err != nil {
		return fmt.Errorf("finish SMTP message encoding: %w", err)
	}
	writer, err := client.Data()
	if err != nil {
		return fmt.Errorf("SMTP DATA: %w", err)
	}
	if _, err := writer.Write(message.Bytes()); err != nil {
		return fmt.Errorf("write SMTP message: %w", err)
	}
	if err := writer.Close(); err != nil {
		return fmt.Errorf("accept SMTP message: %w", err)
	}
	// DATA acceptance determines success; a failed QUIT must not trigger a retry.
	_ = client.Quit()
	return nil
}
