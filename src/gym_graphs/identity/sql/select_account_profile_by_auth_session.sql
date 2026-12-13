select u.name, u.email_address, u.weight_unit,
       u.one_rep_max_algorithm
from users u
join auth_sessions s on s.user_id = u.id
where s.id = $1;
