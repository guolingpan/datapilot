SET enable_spill = true;

-- drop table dwd.`dwd_app_event_ad_income_1d`;
-- CREATE TABLE dwd.`dwd_app_event_ad_income_1d` (
--   `dt` date NOT NULL COMMENT "日期",
--   `event_id` varchar(65533) NOT NULL COMMENT "事件id",
--   `event_name` varchar(65533) NOT NULL COMMENT "事件名称",
--   `event_extra` varchar(65533) NULL COMMENT "扩展属性",
--   `event_time` datetime NULL COMMENT "客户端事件时间",
--   `uid` bigint(20) NULL COMMENT "用户user_id",
--   `campaign_id` varchar(65533) NULL COMMENT "",
--   `ad_match_id` bigint   NULL COMMENT "",
--   `system_name` varchar(65533) NULL COMMENT "系统名称",
--   `language` varchar(65533) NULL COMMENT "语言",
--   `os_version` varchar(65533) NULL COMMENT "操作系统版本",
--   `device_id` varchar(65533) NULL COMMENT "设备id",
--   `app_version` varchar(65533) NULL COMMENT "app版本",
--   `app_language` varchar(65533) NULL COMMENT "app语言",
--   `ip_address` varchar(65533) NULL COMMENT "ip地址",
--   `country_code` varchar(65533) NULL COMMENT "国家",
--   `model` varchar(65533) NULL COMMENT "model",
--   `server_time` datetime NULL COMMENT "服务器接收时间",
--   `localtime` datetime NULL COMMENT "localtime",
--   `checktime` datetime NULL COMMENT "checktime",
--   `session_id` varchar(65533) NULL COMMENT "session_id"
-- ) ENGINE=OLAP
-- PRIMARY KEY(`dt`,`event_id`, `event_name`)
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(dt, event_id);





-- insert overwrite dwd.`dwd_app_event_ad_income_1d`
-- -- partition(dt='${date_var}')
-- select
-- a.`day` dt
-- ,a.`event_id`
-- ,a.`event_name`
-- ,a.`event_extra`
-- ,a.`event_time`
-- ,a.`uid`
-- ,COALESCE(d.campaign_id,c.campaign_id)   `campaign_id`
-- ,COALESCE(d.id,c.id)   `ad_match_id`

-- -- ,ifnull(case when c.user_id is null       then  null
-- --      when c.short_play_id is null then  c.campaign_id
-- --      when d.campaign_id is null   then  c.campaign_id
-- --      else d.campaign_id           end,'')  campaign_id

-- -- ,ifnull(case when c.user_id is null       then  null
-- --      when c.short_play_id is null then  c.id
-- --      when d.id is null            then  c.id
-- --      else d.id                    end,0)   ad_match_id


-- ,a.`system_name`
-- ,a.`language`
-- ,a.`os_version`
-- ,a.`device_id`
-- ,a.`app_version`
-- ,a.`app_language`
-- ,a.`ip_address`
-- ,a.`country_code`
-- ,a.`model`
-- ,a.`server_time`
-- ,a.`localtime`
-- ,a.`checktime`
-- ,a.`session_id`
-- from (
--     select
--     *
--     from src.src_app_event_all
--     where event_name = 'ad_impressions' and `day` = to_date('${date_var}')
-- )  a
-- left join (
--     select
--      id,
--      if(user_id is null or trim(user_id) = '','0',trim(user_id))  user_id
--     from  ods.ods_bs_user
-- ) b  on a.uid = b.user_id
-- left join  (
--     select
--         id,
--         user_id,
--         uid,
--         campaign_id,
--         short_play_id
--     from
--     (
--         select
--         *,
--         row_number() over(partition by user_id order by id desc )  ro
--         from ods.ods_bs_ad_match
--         where  is_merge = 2 and is_match = 1 and trim(campaign_id) <>  ''
--     )  t  where ro = 1
-- ) c  on b.id = c.uid
-- left join (

--     select
--         id,
--         user_id,
--         uid,
--         campaign_id,
--         short_play_id
--     from
--     (
--             select
--             *,
--             row_number() over(partition by user_id,short_play_id  order by create_time desc ) ro
--             from ods.ods_bs_ad_match
--             where
--             to_date(create_time + interval 8 hour) > to_date('${date_var}' - interval 7 day)
--             and is_merge=2
--             and is_match=1
--             and is_valid_report_v3 =1
--             and trim(campaign_id) <>  ''
--     ) t  where ro = 1

-- ) d on b.id = d.uid and c.short_play_id = d.short_play_id;







insert overwrite dwd.`dwd_app_event_ad_income_1d`
 partition(dt='${date_var}')
select
a.`day` dt
,a.`event_id`
,a.`event_name`
,a.`event_extra`
,a.`event_time`
,a.`uid`
,c.campaign_id
,c.id  ad_match_id
,a.`system_name`
,a.`language`
,a.`os_version`
,a.`device_id`
,a.`app_version`
,a.`app_language`
,a.`ip_address`
,a.`country_code`
,a.`model`
,a.`server_time`
,a.`localtime`
,a.`checktime`
,a.`session_id`
from (
    select
    *
    from src.src_app_event_all
    where event_name = 'ad_impressions' and `day` = to_date('${date_var}')
)  a
left join (
    select
     id,
     if(user_id is null or trim(user_id) = '','0',trim(user_id))  user_id
    from  ods.ods_bs_user
) b  on a.uid = b.user_id
left join  (
    select
        id,
        user_id,
        uid,
        campaign_id,
        short_play_id,
        create_time,
        create_time2
    from
    (
        select
        *,
        lead(create_time,1,'9999-12-31 23:59:59') over(partition by user_id order by create_time)  create_time2
        from ods.ods_bs_ad_match
        where  is_valid_report_v3 = 1 and trim(campaign_id) <>  ''
    )  t
) c  on b.user_id = c.uid and a.server_time >=c.create_time and a.server_time <c.create_time2
