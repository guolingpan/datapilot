insert into ads.ads_user_pay_active_retention_research_1d
select reg_dt as dt,md5_key,retention_day,country_code,platform,os_version,app_language,app_version,channel,short_play_code,
       short_play_name,campaign_id,campaign_name,optimizer,optimizer_set_id,invest,subscription,inapp,
       new_user_cnt,retention_user_cnt,now() as etl_tm
from ads.ads_user_pay_active_retention_research_1d_mid
where dt='${date_var}';