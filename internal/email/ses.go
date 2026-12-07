package email

import (
	"context"
	"fmt"

	"github.com/aws/aws-sdk-go-v2/aws"
	"github.com/aws/aws-sdk-go-v2/service/sesv2"
	"github.com/aws/aws-sdk-go-v2/service/sesv2/types"
)

type sesClient interface {
	SendEmail(context.Context, *sesv2.SendEmailInput, ...func(*sesv2.Options)) (*sesv2.SendEmailOutput, error)
}

type SES struct {
	client sesClient
	from   EmailAddress
}

func NewSES(client sesClient, from EmailAddress) *SES {
	return &SES{client: client, from: from}
}

func (s *SES) Send(ctx context.Context, to EmailAddress, message Message) error {
	_, err := s.client.SendEmail(ctx, &sesv2.SendEmailInput{
		FromEmailAddress: aws.String(string(s.from)),
		Destination:      &types.Destination{ToAddresses: []string{string(to)}},
		Content: &types.EmailContent{Simple: &types.Message{
			Subject: &types.Content{Data: aws.String(message.Subject), Charset: aws.String("UTF-8")},
			Body: &types.Body{
				Text: &types.Content{Data: aws.String(message.Text), Charset: aws.String("UTF-8")},
				Html: &types.Content{Data: aws.String(message.HTML), Charset: aws.String("UTF-8")},
			},
		}},
	})
	if err != nil {
		return fmt.Errorf("send SES email: %w", err)
	}
	return nil
}
