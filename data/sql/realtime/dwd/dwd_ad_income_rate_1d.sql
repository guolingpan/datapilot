


-- drop table if exists dwd.dwd_ad_income_rate_1d;
-- create table  dwd.dwd_ad_income_rate_1d(
--     `dt` date NOT NULL COMMENT "分区",
--     `country_code` varchar(10) NOT NULL COMMENT "国家编码",
--     `ad_unit` varchar(100) NOT NULL COMMENT "广告单元id",
--     `rate`  double NULL COMMENT "广告平台实际收入和埋点收入比值"
-- )
-- PRIMARY KEY (dt,country_code,ad_unit)
-- PARTITION BY date_trunc('day', dt);






insert overwrite dwd.dwd_ad_income_rate_1d PARTITION(dt='${date_var}')

select
 a.dt
 ,a.country_code
 ,a.ad_unit
 ,COALESCE(estimatedEarnings/real_dollar,1)
from
(
    select
        stat_date dt
        ,country  country_code
        ,ad_unit -- 广告单元id
        ,sum(ifnull(estimated_earnings,0)) estimatedEarnings -- adMob广告收入
    from ods.ods_mg_admob_income
    where stat_date = to_date('${date_var}')
    group by stat_date,country
        ,ad_unit
) a

left join

(
    select
        dt
        ,user_country_code
        ,get_json_object(event_extra,"$.ad_unit_id")       ad_unit
        ,sum(get_json_object(event_extra,"$.ecpm"))        real_dollar
    from dwd.dwd_app_event_all_ad_impressions_1d
    where dt =  to_date('${date_var}')
    group by dt ,user_country_code, get_json_object(event_extra,"$.ad_unit_id")
) b on a.dt = b.dt and lower(a.country_code) = lower(b.user_country_code) and a.ad_unit = b.ad_unit;
