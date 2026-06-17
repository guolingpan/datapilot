
      insert overwrite ads.`ads_bi_third_funnel_conversion_data_1d` partition(dt='${date_var}')
with third as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version,scene,`from`
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,
			   cast(parse_json(event_extra) -> 'scene' as string) as scene,
			   cast(parse_json(event_extra) -> 'from' as string) as `from`,
               row_number() over(partition by dt,event_id,event_name order by server_time desc) rn
        from dwd.dwd_flow_app_event_all_view
        where dt='${date_var}'and event_name in('third_party_payment_page_show','third_party_payment_pay_now_click')
            and user_id is not null
    ) a1
    where rn=1
)

,

base_data as (

select a.dt,a.user_id,a.country_code,a.sys_language,a.platform,
a.scene,
a.`from`,
if(a.dt=date(acc.create_time),1,2) as user_type, 
b.user_id as clcik_user
from third a 
    inner join dim.dim_user_account_view acc on a.user_id=acc.user_id

LEFT JOIN -- --------点击数据 -----------
( select dt,user_id,a.country_code,a.sys_language,a.platform,
scene,`from`
from third a 
where event_name= 'third_party_payment_pay_now_click'
) b 
    ON a.user_id = b.user_id 
   AND a.dt = b.dt 
   AND a.scene  = b.scene
   and a.`from`=b.`from`
   AND a.country_code = b.country_code
   AND a.sys_language = b.sys_language
   AND a.platform = b.platform
 where a.event_name= 'third_party_payment_page_show'
 group by 1,2,3,4,5,6,7,8,9
)
           
        
select a.dt,a.country_code,a.sys_language,a.platform,
a.scene,
a.`from`,
a.user_type, 
count(distinct a.user_id) as show_unt,
count(distinct a.clcik_user)  as click_unt,
count(distinct b.user_id) as pay_unt	,
now() as etl_tm	
		from 
base_data a 
left join 
(
 select dt,user_id from  dwm.dwm_trade_user_order_1d a 
  where a.dt='${date_var}'   and a.order_type in (3,4,5,6)  and a.order_status in (2 ,5) group by 1,2 
  union all 
   select dt,user_id from dwd.dwd_trade_subscription_user_view a 
  where a.dt='${date_var}'   and a.order_type in (3,4,5,6)   and a.status in (1,2,5)  group by 1,2 

)  b 
on a.dt=b.dt and a.user_id =b.user_id 
group by 1,2,3,4,5,6,7








 


/*
 CREATE TABLE ads.`ads_bi_third_funnel_conversion_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_language` varchar(65533) NULL COMMENT "语言",
  `platform` int(11) NULL COMMENT "平台",
    `scene` varchar(65533) NULL COMMENT "场景",
  `user_type` int(11) NULL COMMENT "1：新用户 2：老用户",
  `show_unt` int(11) NULL COMMENT " 曝光人数 ",
  `click_unt` int(11) NULL COMMENT " 点击人数 ",
  `pay_unt` int(11) NULL COMMENT " 付费人数 ",

  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
DUPLICATE KEY(`dt`, `country_code`)
COMMENT "三方支付-漏斗转化数据"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`country_code`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);





数分提供的sql 

WITH tmp1 AS (
    SELECT
        toDate(a.day) AS day,
        toString(a.uid) AS user_id,
        JSONExtractString(event_params, 'scene') AS error_code,
        ifnull(a.country_code,'')  AS country_code,
        ifnull(a.language,'')      AS language,
        ifnull(a.system_name,'')   AS system_name
    FROM bs_app_event AS a
    WHERE a.event_name = 'third_party_payment_show'
      AND a.day = '2026-01-20'
    GROUP BY day, user_id, error_code, country_code, language, system_name
),

tmp2 AS (
    SELECT
        toDate(a.day) AS day,
        toString(a.uid) AS user_id,
        JSONExtractString(event_params, 'scene') AS error_code,
        ifnull(a.country_code,'')  AS country_code,
        ifnull(a.language,'')      AS language,
        ifnull(a.system_name,'')   AS system_name
    FROM bs_app_event AS a
    WHERE a.event_name = 'third_party_payment_click'
      AND a.day = '2026-01-20'
    GROUP BY day, user_id, error_code, country_code, language, system_name
),

tmp3 AS (
    SELECT
        toStartOfDay(addHours(toDateTime(pay_time), 8)) AS day,
        toString(user_id) AS user_id
    FROM bs_order FINAL
    WHERE is_test = '2'
      AND order_status IN ('2','5')
      AND order_type IN (3,4,5,6)
      AND toStartOfDay(addHours(toDateTime(pay_time), 8)) = '2026-01-20'
    GROUP BY day, user_id

    UNION ALL

    SELECT
        toStartOfDay(addHours(toDateTime(create_time), 8)) AS day,
        toString(user_id) AS user_id
    FROM bs_subscription_user FINAL
    WHERE is_test = '2'
      AND status IN (1,2,5)
      AND order_type IN (3,4,5,6)
      AND toStartOfDay(addHours(toDateTime(create_time), 8)) = '2026-01-20'
    GROUP BY day, user_id
)

SELECT
    a.day,
    a.country_code,
    a.language,
    a.system_name,
    a.error_code,
    countDistinctIf(a.user_id, a.user_id <> '') AS show_user,
    countDistinctIf(b.user_id, b.user_id <> '') AS click_user,
    countDistinctIf(c.user_id, c.user_id <> '') AS pay_user

FROM tmp1 a
LEFT JOIN tmp2 b 
    ON a.user_id = b.user_id 
   AND a.day = b.day 
   AND a.error_code = b.error_code
   AND a.country_code = b.country_code
   AND a.language = b.language
   AND a.system_name = b.system_name

LEFT JOIN tmp3 c 
    ON b.user_id = c.user_id 
   AND b.day = c.day

GROUP BY
    a.day,
    a.country_code,
    a.language,
    a.system_name,
    a.error_code
ORDER BY countDistinctIf(c.user_id, c.user_id <> '') desc
*/