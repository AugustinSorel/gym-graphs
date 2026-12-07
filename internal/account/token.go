package account

import (
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"errors"
	"fmt"
	"strconv"
	"strings"

	"github.com/AugustinSorel/gym-graphs/internal/id"
)

type SessionSecret [32]byte
type SessionSecretHash [32]byte
type SignUpToken string
type AuthToken string

var ErrInvalidSessionToken = errors.New("invalid session token")

func NewSessionSecret() SessionSecret {
	var secret SessionSecret
	rand.Read(secret[:])
	return secret
}

func (s SessionSecret) Hash() SessionSecretHash {
	return SessionSecretHash(sha256.Sum256(s[:]))
}

func newSignUpToken(sessionID id.SignUpSessionID, secret SessionSecret) SignUpToken {
	return SignUpToken(secret.encode(int32(sessionID)))
}

func newAuthToken(sessionID id.AuthSessionID, secret SessionSecret) AuthToken {
	return AuthToken(secret.encode(int32(sessionID)))
}

func (t SignUpToken) parse() (id.SignUpSessionID, SessionSecret, error) {
	sessionID, secret, err := parseSessionToken(string(t))
	return id.SignUpSessionID(sessionID), secret, err
}

func (t AuthToken) parse() (id.AuthSessionID, SessionSecret, error) {
	sessionID, secret, err := parseSessionToken(string(t))
	return id.AuthSessionID(sessionID), secret, err
}

func (s SessionSecret) encode(sessionID int32) string {
	encodedSecret := base64.StdEncoding.EncodeToString(s[:])
	return fmt.Sprintf("%d.%s", sessionID, encodedSecret)
}

func parseSessionToken(raw string) (int32, SessionSecret, error) {
	var secret SessionSecret

	if len(raw) > 55 {
		return 0, secret, ErrInvalidSessionToken
	}

	idText, encodedSecret, ok := strings.Cut(raw, ".")
	if !ok {
		return 0, secret, ErrInvalidSessionToken
	}

	id, err := strconv.ParseInt(idText, 10, 32)
	if err != nil || id <= 0 || strconv.FormatInt(id, 10) != idText {
		return 0, secret, ErrInvalidSessionToken
	}

	decoded, err := base64.StdEncoding.Strict().DecodeString(encodedSecret)
	if err != nil || len(decoded) != len(secret) || base64.StdEncoding.EncodeToString(decoded) != encodedSecret {
		return 0, secret, ErrInvalidSessionToken
	}

	copy(secret[:], decoded)
	return int32(id), secret, nil
}
