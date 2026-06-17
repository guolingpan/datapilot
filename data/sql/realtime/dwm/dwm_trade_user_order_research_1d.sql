insert overwrite dwm.dwm_trade_user_order_research_1d partition(dt='${date_var}')
select
  a.dt,
  ifnull(m.fixed_user_id, a.user_id) as user_id,
  a.sku_id,
  a.sku_type,
  a.order_type,
  a.platform,
  a.order_status,
  a.app_version,
  a.app_language,
  a.campaign_id,
  a.campaign_id_v5,
  a.ad_match_id,
  a.ad_match_id_v5,
  a.short_play_id,
  a.episode,
  a.reg_tm,
  a.reg_days,
  a.reg_device_id,
  a.reg_country_code,
  a.reg_platform,
  a.fst_unlock_sp_id,
  a.country_code,
  a.sku_name,
  a.pay_cnt,
  a.pay_amt,
  a.pay_net_amt,
  a.fst_tm,
  a.lst_tm,
  a.etl_tm
from dwm.dwm_trade_user_order_1d a
left join (
  /*人级映射：同一天同一个 raw_user_id 只保留一个 fixed_user_id */
  select
    dt,
    raw_user_id,
    max(fixed_user_id) as fixed_user_id
  from dwm.dwm_order_fix_decision_1d
  where dt = '${date_var}'
  group by dt, raw_user_id
) m
  on a.dt = m.dt
 and a.user_id = m.raw_user_id
where a.dt = '${date_var}';