package account

import (
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"errors"
	"fmt"
	"strconv"
	"strings"
)

type SessionSecret [32]byte
type SessionSecretHash [32]byte
type SessionToken string

var ErrInvalidSessionToken = errors.New("invalid session token")

func NewSessionSecret() SessionSecret {
	var secret SessionSecret
	rand.Read(secret[:])
	return secret
}

func (s SessionSecret) Hash() SessionSecretHash {
	return SessionSecretHash(sha256.Sum256(s[:]))
}

func (s SessionSecret) Encode(sessionID int32) SessionToken {
	encodedSecret := base64.StdEncoding.EncodeToString(s[:])
	return SessionToken(fmt.Sprintf("%d.%s", sessionID, encodedSecret))
}

func ParseSessionToken(raw string) (int32, SessionSecret, error) {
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
