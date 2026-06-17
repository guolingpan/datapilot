

delete from dwd.dwd_bs_order_research where date(hours_add(pay_time, 8)) = '${date_var}';

insert into dwd.dwd_bs_order_research

select 
id,
sku_id,
pay_amount,
create_by,
create_time,
update_by,
update_time,
remark,
ifnull(b.fixed_user_id,user_id) user_id,
order_no,
pay_time,
order_status,
sku_type,
platform,
coins,
give_coins,
is_test,
report,
naturally_install,
currency,
quantity,
pay_token,
signature,
dollar,
is_retain,
given_coin_type,
client_version,
config_version,
external_id,
utm_source,
match_source,
order_type,
campaign_id,
ad_match_id,
short_play_id,
episode,
del_flag,
real_dollar_net,
fee_rate,
language_code,
coupon_id,
campaign_id_v5,
ad_match_id_v5,
strategy_id,
activity_id,
country_code,
product_id,
sku1_id
from ods.ods_bs_order  a 
left join (
  /*人级映射：同一天同一个 raw_user_id 只保留一个 fixed_user_id */
  select
    dt,
    raw_user_id,
    max(fixed_user_id) as fixed_user_id
  from dwm.dwm_order_fix_decision_1d
  where dt = '${date_var}'
  group by dt, raw_user_id
) b  on a.user_id = b.raw_user_id
where date(hours_add(a.pay_time, 8)) = '${date_var}'
