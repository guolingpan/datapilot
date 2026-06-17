
insert  overwrite ads.ads_wide_short_play_member_amt_1d partition(dt='${date_var}')
  select
    dt
    ,short_play_code
   --  ,sum(seconds) seconds
    ,sum(b.member_value * a.seconds/a.total_seconds)  member_amount
	,now() as etl_tm
    from (
 select
 dt
 ,user_id
 ,short_play_code
 ,sum(eff_watch_times) as seconds
 ,max(total_seconds) total_seconds
   from (
select dt,user_id ,short_play_code,eff_watch_times,
  sum(eff_watch_times) over(partition by user_id) total_seconds
  from  dwm.dwm_watch_user_play_time_real_1d a 
 where dt ='${date_var}'
 ) t
 group by 1,2,3
    ) a
    left join (
    select
        user_id,sum(real_dollar * member_seconds/def_member_seconds)  member_value
    from  (
 select 
 user_id,real_dollar,
 case when date(start_time) = '${date_var}' then   UNIX_TIMESTAMP(date(start_time + interval 1 day)) - UNIX_TIMESTAMP(start_time)
       when date(end_time) = '${date_var}' then   UNIX_TIMESTAMP(end_time) - UNIX_TIMESTAMP(date(end_time))
                else 86400  end  member_seconds,
  case split_part(sku_id,'.',6) when 'week'  then 7 * 24 * 3600
                               when 'month' then 30 * 24 * 3600
                               when 'year'  then 365 * 24 * 3600  else 0 end def_member_seconds
  from  dwd.dwd_trade_subscription_user_view  a
  where date(end_time)>= '${date_var}' and date(start_time) <= '${date_var}' and status in (1,2,5) and first_subscription <> 1
        ) t
        group by 1
    ) b on a.user_id = b.user_id
    group by 1,2