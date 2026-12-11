import gleam/erlang/process
import gleam/otp/static_supervisor
import gleam/result
import gym_graphs/config
import gym_graphs/ctx
import gym_graphs/mail/ses
import gym_graphs/mail/smtp
import gym_graphs/web/router
import mist
import pog
import wisp
import wisp/wisp_mist

pub fn main() {
  wisp.configure_logger()

  let assert Ok(config) = config.load()

  let pool_name = process.new_name("db_pool")
  let db = pog.named_connection(pool_name)

  let mailer = case config.mailer {
    config.SmtpMailer(host:, port:, from_address:) ->
      smtp.new(host, port, from_address)
    config.SesMailer(access_key_id:, secret_access_key:, region:, from_address:) ->
      ses.new(access_key_id, secret_access_key, region, from_address)
  }

  let ctx = ctx.new(db, mailer)

  let assert Ok(pool_child) =
    pog.url_config(pool_name, config.database_url)
    |> result.map(pog.connection_parameter(_, "TimeZone", "UTC"))
    |> result.map(pog.supervised)

  let http_child =
    router.handle_request(_, ctx)
    |> wisp_mist.handler(config.secret_key_base)
    |> mist.new
    |> mist.bind("0.0.0.0")
    |> mist.port(8000)
    |> mist.supervised

  let assert Ok(_) =
    static_supervisor.new(static_supervisor.OneForOne)
    |> static_supervisor.add(http_child)
    |> static_supervisor.add(pool_child)
    |> static_supervisor.start

  process.sleep_forever()
}
//TODO: cache
//TODO: rate limiter
