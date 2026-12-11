import gym_graphs/identity/email_verification_code.{type EmailVerificationCode}
import gym_graphs/mail
import lustre/attribute
import lustre/element
import lustre/element/html

pub fn sign_up_code(code: EmailVerificationCode) -> mail.Content {
  code_mail(code, "Your Verification Code", "Your verification code")
}

pub fn password_reset_code(code: EmailVerificationCode) -> mail.Content {
  code_mail(code, "Reset Your Password", "Your password reset code")
}

fn code_mail(
  code: EmailVerificationCode,
  heading: String,
  subject: String,
) -> mail.Content {
  let code = email_verification_code.to_string(code)

  let document =
    html.html([attribute.attribute("lang", "en")], [
      html.head([], [
        html.meta([attribute.attribute("charset", "UTF-8")]),
        html.meta([
          attribute.attribute("name", "viewport"),
          attribute.attribute(
            "content",
            "width=device-width, initial-scale=1.0",
          ),
        ]),
      ]),
      html.body(
        [
          attribute.attribute(
            "style",
            "margin: 0; font-family: Arial, sans-serif;",
          ),
        ],
        [
          html.div(
            [
              attribute.attribute(
                "style",
                "margin: 48px auto; padding: 48px; text-align: center;",
              ),
            ],
            [
              html.h1(
                [
                  attribute.attribute(
                    "style",
                    "font-size: 48px; color: #000; font-weight: normal; margin: 0 0 16px;",
                  ),
                ],
                [element.text(heading)],
              ),
              html.strong(
                [
                  attribute.attribute(
                    "style",
                    "display: inline-block; font-weight: bold; font-size: 32px; background-color: #000; color: #fff; padding: 32px; margin: 32px 0;",
                  ),
                ],
                [element.text(code)],
              ),
              html.div(
                [
                  attribute.attribute(
                    "style",
                    "font-size: 12px; color: #aaaaaa; margin-top: 32px;",
                  ),
                ],
                [
                  html.p([], [
                    element.text(
                      "If you did not request this code, you can safely ignore this email.",
                    ),
                  ]),
                  html.p([], [
                    element.text(
                      "This is an automated message. Please do not reply.",
                    ),
                  ]),
                ],
              ),
            ],
          ),
        ],
      ),
    ])

  mail.Content(
    subject:,
    text: subject
      <> " is "
      <> code
      <> ".\n\n"
      <> "If you did not request this code, you can safely ignore this email.\n"
      <> "This is an automated message. Please do not reply.",
    html: element.to_document_string(document),
  )
}
