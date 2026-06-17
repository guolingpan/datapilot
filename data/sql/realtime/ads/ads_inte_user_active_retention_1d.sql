-- 增量写入
insert into ads.ads_inte_user_active_retention_1d
select active_dt as dt,md5_key,retention_day,country_code,platform,app_language,app_version,campaign_id,campaign_name,short_play_code,
       short_play_name,channel,invest,optimizer,optimizer_set_id,active_user_unt,retention_user_unt,now() as etl_tm
from ads.ads_inte_user_active_retention_1d_mid2
where dt='${date_var}';