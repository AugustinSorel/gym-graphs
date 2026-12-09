update users set password_hash = $2 where id = $1 returning id;
